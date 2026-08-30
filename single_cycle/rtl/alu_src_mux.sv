module alu_src_mux(
    input logic [31:0] rd2, immext,
    output logic [31:0] srcb,
    input logic alusrc
);

    always_comb begin
        if (alusrc) begin
            srcb = rd2;
        end else begin
            srcb = immext;
        end
    end

endmodule