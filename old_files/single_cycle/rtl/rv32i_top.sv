module rv32i_top(
    input logic clk, rst
);

    logic [31:0] w_instr;
    logic [1:0] w_immsrc;
    logic w_alusrc;
    logic w_wrt_en;
    logic w_resultsrc;
    logic w_memwrite, w_zero;
    logic [2:0] w_alucontrol;
    control_unit u_cu(
        .op(w_instr[6:0]),
        .funct3(w_instr[14:12]),
        .funct7_5(w_instr[30]),
        .pcsrc(w_pcsrc),
        .resultsrc(w_resultsrc),
        .memwrite(w_memwrite),
        .alusrc(w_alusrc),
        .regwrite(w_wrt_en),
        .alucontrol(w_alucontrol),
        .immsrc(w_immsrc),
        .zero(w_zero)
    );

    logic w_pcsrc;
    logic [31:0] w_pcnext, w_pc_plus4;
    logic [31:0] w_pc_target;
    pcmux u_pmux(
        .pc_plus4(w_pc_plus4),
        .pc_target(w_pc_target),
        .pcsrc(w_pcsrc),
        .pcnext(w_pcnext)
    );

    logic [31:0] w_pc;
    pcreg u_preg(
        .clk(clk), 
        .rst(rst),
        .pcnext(w_pcnext),
        .pc(w_pc)
    );

    pc_p4 u_pcp4(
        .pc(w_pc),
        .pc_plus4(w_pc_plus4)
    );

    inst_mem u_im(
        .PC(w_pc),
        .inst(w_instr)
    );  

    logic [31:0] w_rd1, w_rd2;
    logic [31:0] w_rd3;
    reg_file u_rf(
        .clk(clk),
        .rst(rst),
        .rs1_addr(w_instr[19:15]),
        .rs2_addr(w_instr[24:20]),
        .rs1(w_rd1),
        .rs2(w_rd2),
        .rd_addr(w_instr[11:7]),
        .rd_data(w_rd3),
        .wrt_en(w_wrt_en)
    );

    logic [31:0] w_imm_out;
    imm_extend u_ie(
        .instr_p(w_instr[31:7]),
        .immsrc(w_immsrc),
        .imm_out(w_imm_out)
    );

    logic [31:0] w_srcb;
    alu_src_mux u_asm(
        .rd2(w_rd2),
        .immext(w_imm_out),
        .srcb(w_srcb),
        .alusrc(w_alusrc)
    );

    logic [31:0] w_alu_result;
    alu u_alu(
        .srca(w_rd1),
        .srcb(w_srcb),
        .alu_control(w_alucontrol),
        .zero(w_zero),
        .alu_result(w_alu_result)
    );

    pc_branch_adder u_pca(
        .pc(w_pc),
        .immext(w_imm_out),
        .pc_target(w_pc_target)
    );

    logic [31:0] w_mem_data_o;
    data_mem u_dm(
        .clk(clk),
        .rst(rst),
        .memwr(w_memwrite),
        .addr(w_alu_result),
        .in_data(w_rd2),
        .out_data(w_mem_data_o)
    );

    
    result_mux u_rm(
        .alu_res(w_alu_result),
        .mem_out(w_mem_data_o),
        .res_src(w_resultsrc),
        .result(w_rd3)
    );
      

endmodule