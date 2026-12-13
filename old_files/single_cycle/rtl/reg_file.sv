module reg_file(
    input logic clk, rst,
    input logic [4:0] rs1_addr, rs2_addr,
    output logic [31:0] rs1, rs2,
    input logic [4:0] rd_addr, 
    input logic [31:0] rd_data,
    input logic wrt_en
);

    logic [31:0] buff [0:31];

    assign rs1 = buff[rs1_addr];
    assign rs2 = buff[rs2_addr];

    always_ff @(posedge clk) begin
        if (rst) begin
            // i'm not sure what to do here, i'ma just reset the entire buffer
            buff <= '0;
        end else begin
            if (wrt_en) begin
                buff[rd_addr] <= rd_data;
            end else begin
                buff[rd_addr] <= buff[rd_addr];
            end
        end
    end    

endmodule