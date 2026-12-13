module alu_decoder(
    input logic op_5, funct7_5,
    input logic [2:0] funct3,
    input logic [1:0] aluop,
    output logic [2:0] alucontrol
);

    always_comb begin
        unique case ({aluop, funct3, op_5, funct7_5})
            7'b00?????: alucontrol = '0;
            7'b01?????: alucontrol = 3'b001;
            7'b100000?: alucontrol = '0;
            7'b1000010: alucontrol = '0;
            7'b??00011: alucontrol = 3'b001;
            7'b??010??: alucontrol = 3'b101;
            7'b??110??: alucontrol = 3'b011;
            7'b??111??: alucontrol = 3'b010;
            default: alucontrol = '0;
        endcase
    end

endmodule