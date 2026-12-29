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

    
    logic [31:0] pc_reg;

    logic [31:0] inst_q;
    logic inst_valid_q;

    typedef enum logic { 
        IFETCH_REQ,
        IFETCH_WAIT
    } if_state_t;
    if_state_t current_if_state;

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



endmodule

