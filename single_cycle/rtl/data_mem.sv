module data_mem(
    input logic clk, rst, memwr, 
    input logic [31:0] addr, 
    input logic [31:0] in_data, 
    output logic [31:0] out_data
);

    logic [31:0] buff [0:1024];

    assign out_data = buff[addr];

    always_ff @(posedge clk) begin
        if (rst) begin
            buff <= '0;
        end
        else if (memwr) begin
            buff[addr] <= in_data;
        end else begin
            buff[addr] <= buff[addr];
        end
    end

endmodule