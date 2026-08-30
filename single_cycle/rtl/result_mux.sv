module result_mux(
    input logic [31:0] alu_res, mem_out,
    input logic res_src,
    output logic result
);

    always_comb begin
        if (res_src) begin
            result = mem_out;
        end else begin
            result = alu_res;
        end
    end

endmodule