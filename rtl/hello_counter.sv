module hello_counter(
    input logic clk, rst_n, enable,
    output logic[31:0] count
);

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            count <= '0;
        end
        else if (enable) begin
            count <= count + 32'd1;
        end
    end

endmodule

