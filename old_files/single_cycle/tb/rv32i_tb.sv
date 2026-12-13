`timescale 1ns/1ps

module rv32i_tb;


    localparam int NRAND = 50;
    localparam time CLK_PERIOD = 10ns;
    localparam time TIMEOUT = 100us;

    int errors = 0;
    int runs = 0;

    logic clk, rst;
    initial clk = 1'b0;
    always #(CLK_PERIOD/2) clk = ~clk;
    

    rv32i_top u_dut(.*);


    initial begin
        #(TIMEOUT);
        $fatal(1, "timeout!: exceeded %0t without finishing", TIMEOUT);
    end


endmodule