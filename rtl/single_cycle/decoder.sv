module decoder(
    input logic [31:0] inst,
);

    localparam OP_REG = 7'b0110011;
    localparam OP_IMM = 7'b0010011;
    localparam OP_AUIPC = 7'b0010111;
    localparam OP_STORE = 7'b0100011;
    localparam OP_LOAD = 7'b0000011;

    always_comb begin

    end

endmodule
