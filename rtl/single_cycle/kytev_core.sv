module kytev_core(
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
    logic [3:0] w_alu_op;
    logic [2:0] w_funct3;
    logic [1:0] w_alu_src_a;


    // ID/EX pipeline registers
    logic [31:0] rs1_id_ex, rs2_id_ex, pc_id_ex;
    logic [31:0] imm_id_ex;
    logic use_imm_id_ex, inst_valid_id_ex;
    logic [3:0] alu_op_id_ex;
    logic [4:0] rd_addr_id_ex;
    alu_src_a_e alu_src_a_id_ex;
    logic [2:0] funct3_id_ex;

    logic [31:0] inst_id_ex; // only for debugging, have to delete when synthesizeing. 

    logic reg_write_id_ex, mem_read_id_ex, mem_write_id_ex; // these have to be resettable, or garbage values can affect architectural state


    // instruction fetch stage
    always_ff @(posedge clk) begin
        if (!rstn) begin
            pc_reg <= '0; // todo: is this actually going to go to zero?
        end else begin
            pc_reg <= pc_reg + 32'd4; // todo: have to add for branchings 
        end
    end

    assign pc = pc_reg;
    assign pc_valid = (current_if_state == IFETCH_REQ);

    always_ff @(posedge clk) begin
        if (!rstn) begin
            current_if_state <= IFETCH_REQ;
        end else begin

            case (current_if_state) 
                IFETCH_REQ: begin
                    pc_valid <= 1'b1;
                    if (imem_ready) begin
                        current_state <= IFETCH_WAIT;
                    end
                end

                IFETCH_WAIT: begin
                    pc_valid <= 1'b0;
                    if (inst_valid) begin
                        current_state <= IFETCH_REQ;
                        inst_q <= inst;
                        inst_valid_q <= inst_valid;
                    end
                end
            endcase
        end
    end

    always_ff @(posedge clk) begin
        if (current_if_state == IFETCH_WAIT && inst_valid) begin
            inst_q <= inst;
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
        .funct3(w_funct3)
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
        .rd_addr(w_rd_addr),
        .rd_data(),
        .wrt_en()
    );


    always_ff @(posedge clk) begin
        if (!rstn) begin
            inst_valid_id_ex <= '0;
            reg_write_id_ex <= 1'b0;
            mem_read_id_ex <= 1'b0;
            mem_write_id_ex <= 1'b0;
        end else begin
            inst_valid_id_ex <= inst_valid_q;
            reg_write_id_ex <= w_reg_write && inst_valid_q;
            mem_read_id_ex <= w_mem_read && inst_valid_q;
            mem_write_id_ex <= w_mem_write && inst_valid_q;
        end
    end


    always_ff @(posedge clk) begin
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


    alu u_alu(
        .a(use_npc_id_ex ? np_id_ex:rs1_id_ex),
        .b(use_imm_id_ex ? imm_id_ex:rs2_id_ex),
        .alu_op(alu_op_id_ex),
        .result()
    );



endmodule

