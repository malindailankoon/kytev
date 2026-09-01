module control_unit(
    input logic [6:0] op,
    input logic [3:0] funct3, 
    input logic funct7_5,
    output logic zero, pcsrc, resultsrc, memwrite, alusrc, regwrite,
    output logic [2:0] alucontrol, 
    output logic [1:0] immsrc
);

    logic branch;
    logic [1:0] aluop_w;
    assign pcsrc = branch && zero;

    main_decoder u_md(
        .op(op),
        .resultsrc(resultsrc),
        .memwrite(memwrite),
        .alusrc(alusrc),
        .regwrite(regwrite);
        .branch(branch),
        .immsrc(immsrc),
        .aluop(aluop_w)
    );

    alu_decoder u_ad(
        .op_5(op[5]),
        .funct7_5(funct7_5),
        .funct3(funct3),
        .aluop(aluop_w),
        .alucontrol(alucontrol)
    );

endmodule