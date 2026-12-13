module pcreg(
    input logic clk, rst,
    input logic [31:0] pcnext,
    output logic [31:0] pc
);

    always_ff @(posedge clk) begin
        if (rst) begin
            pc <= '0;
        end else begin
            pc <= pcnext;
        end
    end

endmodule