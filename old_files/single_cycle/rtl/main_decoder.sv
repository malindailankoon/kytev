module main_decoder(
    input logic [6:0] op,
    output logic resultsrc, memwrite, alusrc, regwrite, branch,
    output logic [1:0] immsrc, aluop
);

    always_comb begin
        unique case (op)
            7'b0000011: begin
                regwrite = 1;
                immsrc = 2'b00;
                alusrc = 1;
                memwrite = 0;
                resultsrc = 1;
                branch = 0;
                aluop = 2'b00;
            end
            7'b0100011: begin
                regwrite = 0;
                immsrc = 2'b01;
                alusrc = 1;
                memwrite = 1;
                resultsrc = 1; // this is technically x, so it don't matter
                branch = 0;
                aluop = 2'b00;
            end
            7'b0110011: begin
                regwrite = 1;
                immsrc = 2'b00; // xx
                alusrc = 0;
                memwrite = 0;
                resultsrc = 0;
                branch = 0;
                aluop = 2'b10;
            end
            7'b1100011: begin
                regwrite = 0;
                immsrc = 2'b10;
                alusrc = 0;
                memwrite = 0;
                resultsrc = 1; // x
                branch = 1;
                aluop = 2'b01;
            end
        endcase
    end

endmodule