module inst_mem(
    input logic [31:0] PC,
    output logic [31:0] inst
);

    logic [31:0] buff[0:1024];

    assign inst = buff[PC[9:0]];

endmodule