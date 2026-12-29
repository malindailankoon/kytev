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


    


endmodule

