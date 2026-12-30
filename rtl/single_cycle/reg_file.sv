module reg_file(
    input logic clk,
    input logic [4:0] rs1_addr, rs2_addr,
    output logic [31:0] rs1, rs2,
    input logic [4:0] rd_addr, 
    input logic [31:0] rd_data,
    input logic wrt_en
);

    logic [31:0] buff [0:31];

    assign rs1 = (rs1_addr == 5'd0) ? 32'd0 : buff[rs1_addr];
    assign rs2 = (rs2_addr == 5'd0) ? 32'd0 : buff[rs2_addr];

    always_ff @(posedge clk) begin
        if (wrt_en && (rd_addr != 5'd0)) begin
            buff[rd_addr] <= rd_data;
        end 
    end    

endmodule