module imm_extend(
    input logic [24:0] instr_p, // instr[31:7]
    input logic [1:0] immsrc,
    output logic [31:0] imm_out
);

    always_comb begin
        unique case (immsrc) begin
            2'b00: imm_out = {{20{instr_p[24]}},instr_p[24:13]}; // {{20{instr[31]}}, instr[31:20]}
            2'b01: imm_out = {{20{instr_p[24]}}, instr_p[24:13], instr_p[4:0]}; // {{20{instr[31]}}, instr[31:20], instr[11:7]}
            2'b10: imm_out = {{20{instr_p[24]}},instr_p[0], instr_p[23:18], instr_p[4:1], 1'b0};
            default: imm_out = '0;
        end
    end

endmodule