module pcmux(
    input logic [31:0] pc_plus4,
    input logic [31:0] pc_target,
    input logic pcsrc,
    output logic [31:0] pcnext
);

    always_comb begin
        if (pcsrc) begin
            pcnext = pc_target;
        end else begin
            pcnext = pc_plus4;
        end
    end

endmodule