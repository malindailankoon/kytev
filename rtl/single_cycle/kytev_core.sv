module kytev_core import kytev_pkg::*; (
    input clk, rstn,
    output logic [31:0] pc,
    output logic pc_valid,
    input logic [31:0] inst,
    input logic inst_valid,
    input logic imem_ready,

    output logic [31:0] addr,
    output logic addr_valid,
    output logic [31:0] wdata,
    output logic we,
    output logic [3:0] wstrb,
    input logic [31:0] rdata,
    input logic dresp_valid,
    input logic dmem_ready,


    // debug wires keeping track of instructions being executed
    output logic commit_valid,
    output logic [31:0] commit_pc,
    output logic [31:0] commit_insn,
    output logic [4:0] commit_rd,
    output logic [31:0] commit_wdata
);

    // instruction fetch stage wires and registers
    logic [31:0] pc_reg;

    logic [31:0] inst_q; // the IF/ID pipeline registers
    logic inst_valid_q;
    logic [31:0] pc_if_id;

    typedef enum logic { 
        IFETCH_REQ,
        IFETCH_WAIT
    } if_state_t;
    if_state_t current_if_state;




    // ID stage wires and registers
    logic [4:0] w_rs1_addr, w_rs2_addr, w_rd_addr;
    logic [31:0] w_imm, w_rs1, w_rs2;
    logic w_use_imm, w_reg_write, w_mem_read, w_mem_write;
    alu_op_e w_alu_op;
    logic [2:0] w_funct3;
    alu_src_a_e w_alu_src_a;


    // ID/EX pipeline registers
    logic [31:0] rs1_id_ex, rs2_id_ex, pc_id_ex;
    logic [31:0] imm_id_ex;
    logic use_imm_id_ex, inst_valid_id_ex;
    alu_op_e alu_op_id_ex;
    logic [4:0] rd_addr_id_ex;
    alu_src_a_e alu_src_a_id_ex;
    logic [2:0] funct3_id_ex;

    logic [31:0] inst_id_ex; // only for debugging, have to delete when synthesizeing. 

    logic reg_write_id_ex, mem_read_id_ex, mem_write_id_ex; // these have to be resettable, or garbage values can affect architectural state



    // EX STAGE wires and registers
    logic [31:0] w_alu_a, w_alu_b, w_alu_result;


    // EX/MEM pipeline registers
    logic inst_valid_ex_mem, reg_write_ex_mem, mem_read_ex_mem, mem_write_ex_mem;
    logic [31:0] alu_res_ex_mem, rs2_ex_mem, pc_ex_mem, inst_ex_mem;
    logic [4:0] rd_addr_ex_mem;
    logic [2:0] funct3_ex_mem;
    

    // MEM stage wires
    logic mem_stall;

    typedef enum logic {
        MEM_IDLE,
        MEM_WAIT
    } mem_state_t;
    mem_state_t current_mem_state;

    logic is_mem_op;
    logic mem_done;
    logic [1:0] byte_offset;
    logic [31:0] load_data;

    logic [31:0] rdata_shifted; 


    // MEM/WB pipeline registers
    logic inst_valid_mem_wb;
    logic reg_write_mem_wb;
    logic [31:0] wb_data_mem_wb;
    logic [31:0] pc_mem_wb;
    logic [31:0] inst_mem_wb;
    logic [4:0] rd_addr_mem_wb;



    // instruction fetch stage

    assign pc = pc_reg;
    assign pc_valid = (current_if_state == IFETCH_REQ) && !inst_valid_q;

    always_ff @(posedge clk) begin
        if (!rstn) begin
            pc_reg           <= RESET_PC;
            current_if_state <= IFETCH_REQ;
            inst_valid_q     <= 1'b0;
        end else begin
            // Only clear inst_valid_q when ID/EX actually consumes it (not stalled)
            if (!mem_stall) begin
                inst_valid_q <= 1'b0;
            end

            case (current_if_state)
                IFETCH_REQ: begin
                    if (pc_valid && imem_ready) begin
                        current_if_state <= IFETCH_WAIT;
                    end
                end

                IFETCH_WAIT: begin
                    if (inst_valid) begin
                        current_if_state <= IFETCH_REQ;
                        inst_valid_q     <= 1'b1;
                        pc_reg           <= pc_reg + 32'd4; // todo: branch/jump target later
                    end
                end
            endcase
        end
    end


    always_ff @(posedge clk) begin
        if (current_if_state == IFETCH_WAIT && inst_valid) begin
            inst_q   <= inst;
            pc_if_id <= pc_reg;
        end
    end



    // isntruction decode stage

    decoder u_decoder(
        .inst(inst_q),
        .inst_valid(inst_valid_q),
        .rs1(w_rs1_addr),
        .rs2(w_rs2_addr),
        .rd(w_rd_addr),
        .funct3(w_funct3),
        .imm(w_imm),
        .use_imm(w_use_imm),
        .alu_op(w_alu_op),
        .alu_src_a(w_alu_src_a),
        .reg_write(w_reg_write),
        .mem_read(w_mem_read),
        .mem_write(w_mem_write)
    );

    reg_file u_regfile(
        .clk(clk),
        .rs1_addr(w_rs1_addr),
        .rs2_addr(w_rs2_addr),
        .rs1(w_rs1),
        .rs2(w_rs2),
        .rd_addr(rd_addr_mem_wb),
        .rd_data(wb_data_mem_wb),
        .wrt_en(reg_write_mem_wb)
    );


    always_ff @(posedge clk) begin
        if (!rstn) begin
            inst_valid_id_ex <= '0;
            reg_write_id_ex <= 1'b0;
            mem_read_id_ex <= 1'b0;
            mem_write_id_ex <= 1'b0;
        end else if (!mem_stall) begin
            inst_valid_id_ex <= inst_valid_q;
            reg_write_id_ex <= w_reg_write && inst_valid_q;
            mem_read_id_ex <= w_mem_read && inst_valid_q;
            mem_write_id_ex <= w_mem_write && inst_valid_q;
        end
    end


    always_ff @(posedge clk) begin
        if (!mem_stall) begin
            rs1_id_ex <= w_rs1;
            rs2_id_ex <= w_rs2;
            imm_id_ex <= w_imm;
            use_imm_id_ex <= w_use_imm;
            alu_op_id_ex <= w_alu_op;
            pc_id_ex <= pc_if_id;
            inst_id_ex <= inst_q;
            rd_addr_id_ex <= w_rd_addr;
            funct3_id_ex <= w_funct3;
            alu_src_a_id_ex <= w_alu_src_a;
        end

    end



    // execute stage

    always_comb begin
        case (alu_src_a_id_ex)
            SRC_A_RS1: w_alu_a = rs1_id_ex;
            SRC_A_PC: w_alu_a = pc_id_ex;
            SRC_A_ZERO: w_alu_a = '0;
            default: w_alu_a = rs1_id_ex;
        endcase
    end

    assign w_alu_b = use_imm_id_ex ? imm_id_ex:rs2_id_ex;

    alu u_alu(
        .a(w_alu_a),
        .b(w_alu_b),
        .alu_op(alu_op_id_ex),
        .result(w_alu_result)
    );


    always_ff @(posedge clk) begin
        if (!rstn) begin
            inst_valid_ex_mem <= 1'b0;
            reg_write_ex_mem <= 1'b0;
            mem_read_ex_mem <= 1'b0;
            mem_write_ex_mem <= 1'b0;
        end else if (!mem_stall) begin
            inst_valid_ex_mem <= inst_valid_id_ex;
            reg_write_ex_mem <= reg_write_id_ex;
            mem_read_ex_mem <= mem_read_id_ex;
            mem_write_ex_mem <= mem_write_id_ex;
        end
    end

    always_ff @(posedge clk) begin
        if (!mem_stall) begin
            alu_res_ex_mem <= w_alu_result;
            rs2_ex_mem <= rs2_id_ex;
            pc_ex_mem <= pc_id_ex;
            inst_ex_mem <= inst_id_ex;
            rd_addr_ex_mem <= rd_addr_id_ex;
            funct3_ex_mem <= funct3_id_ex;
        end
    end

    // mem stage

    assign is_mem_op = inst_valid_ex_mem && (mem_read_ex_mem || mem_write_ex_mem);
    assign mem_done = (current_mem_state == MEM_WAIT) && dresp_valid;
    assign mem_stall = is_mem_op && !mem_done;
    assign byte_offset = alu_res_ex_mem[1:0];

    assign addr = alu_res_ex_mem;
    assign addr_valid = (current_mem_state == MEM_IDLE) && is_mem_op;
    assign we = mem_write_ex_mem;


    always_comb begin
        wstrb = 4'b0000;
        wdata = rs2_ex_mem;

        if (mem_write_ex_mem) begin
            case (funct3_ex_mem[1:0])
                2'b00: begin // sb
                    wstrb = 4'b0001 << byte_offset;
                    wdata = {4{rs2_ex_mem[7:0]}};
                end
                2'b01: begin // sh
                    wstrb = byte_offset[1] ? 4'b1100 : 4'b0011;
                    wdata = {2{rs2_ex_mem[15:0]}};
                end
                2'b10: begin // sw
                    wstrb = 4'b1111;
                    wdata = rs2_ex_mem;
                end
                default: begin
                    wstrb = 4'b0000;
                    wdata = rs2_ex_mem;
                end
            endcase
        end
    end


    assign rdata_shifted = rdata >> {byte_offset, 3'b000};

    always_comb begin
        case (funct3_ex_mem)
            3'b000: load_data = {{24{rdata_shifted[7]}}, rdata_shifted[7:0]};  // lb
            3'b001: load_data = {{16{rdata_shifted[15]}}, rdata_shifted[15:0]}; // lh
            3'b010: load_data = rdata;  // lw
            3'b100: load_data = {24'd0, rdata_shifted[7:0]}; // lbu
            3'b101: load_data = {16'd0, rdata_shifted[15:0]}; // lhu
            default: load_data = rdata;
        endcase
    end



    always_ff @(posedge clk) begin
        if (!rstn) begin
            current_mem_state <= MEM_IDLE;
        end else begin
            case (current_mem_state)
                MEM_IDLE: begin
                    if (is_mem_op && dmem_ready) begin
                        current_mem_state <= MEM_WAIT;
                    end
                end

                MEM_WAIT: begin
                    if (dresp_valid) begin
                        current_mem_state <= MEM_IDLE;
                    end
                end
            endcase
        end
    end




    always_ff @(posedge clk) begin
        if (!rstn) begin
            inst_valid_mem_wb <= 1'b0;
            reg_write_mem_wb <= 1'b0;
        end else if (mem_stall) begin
            // Hold a bubble in WB until the memory transaction finishes
            inst_valid_mem_wb <= 1'b0;
            reg_write_mem_wb <= 1'b0;
        end else begin
            inst_valid_mem_wb <= inst_valid_ex_mem;
            reg_write_mem_wb <= reg_write_ex_mem;
        end
    end

    always_ff @(posedge clk) begin
        if (!mem_stall) begin
            wb_data_mem_wb <= mem_read_ex_mem ? load_data : alu_res_ex_mem;
            pc_mem_wb <= pc_ex_mem;
            inst_mem_wb <= inst_ex_mem;
            rd_addr_mem_wb <= rd_addr_ex_mem;
        end
    end



    // wb stage and debug outputs
    assign commit_valid = inst_valid_mem_wb;
    assign commit_pc    = pc_mem_wb;
    assign commit_insn  = inst_mem_wb;
    // For stores/branches, inst[11:7] is immediate bits, not a register.
    // Force commit_rd to 0 whenever no register is actually being written.
    assign commit_rd    = reg_write_mem_wb ? rd_addr_mem_wb : 5'd0;
    assign commit_wdata = reg_write_mem_wb ? wb_data_mem_wb : 32'd0;

endmodule

