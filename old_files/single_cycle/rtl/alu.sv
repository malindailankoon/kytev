module alu(
    input logic [31:0] srca, srcb,
    input logic [2:0] alu_control,
    output logic zero, 
    output logic [31:0] alu_result
);

    logic [31:0] answer;
    assign alu_result = answer;
    assign zero = (answer == '0);

    // logic signed [31:0] signed_srca, signed_srcb;
    // assign signed_srca = signed`(srca);
    // assign signed_srcb = signed`(srcb);

    // always_comb begin
    //     unique case (alu_control)
    //         4'b0000: answer = srca + srcb;
    //         4'b0001: answer = srca - srcb;
    //         4'b0010: answer = srca && srcb;
    //         4'b0011: answer = srca || srcb;
    //         4'b0100: answer = srca ^ srcb;
    //         4'b0101: answer = (signed_srca < signed_srcb)? 32'd1: '0;
    //         4'b0110: answer = (srca < srcb)? 32'd1: '0;
    //         4'b0111: answer = srca << srcb;
    //         4'b1000: answer = srca >> srcb;
    //         4'b1001: answer = srca >>> srcb;
    //     endcase
    // end

    always_comb begin
        unique case (alu_control)
            3'b000: answer = srca + srcb;
            3'b001: answer = srca - srcb;
            3'b010: answer = srca && srcb;
            3'b011: answer = srca || srcb;
            3'b101: answer = (srca < srcb)? 32'd1: '0;
            default: answer = '0;
        endcase
    end

endmodule