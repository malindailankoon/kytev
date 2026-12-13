#include <iostream>
#include <memory>
#include <stdint.h>
#include "Vhello_counter.h"
#include "verilated.h"
#include "verilated_vcd_c.h"



int main(int argc, char **argv) {
    const std::unique_ptr<VerilatedContext> contextp{new VerilatedContext};
    contextp->commandArgs(argc, argv);
    contextp->traceEverOn(true);


    const std::unique_ptr<Vhello_counter> dut{new Vhello_counter{contextp.get()}};

    const std::unique_ptr<VerilatedVcdC> tfp{new VerilatedVcdC};
    dut->trace(tfp.get(), 99);
    tfp->open("hello.vcd");


    dut->clk = 0;
    dut->rst_n = 0;
    dut->enable = 1;
    
    int sim_time = 0;

    for (int cycle=0; cycle <= 16; cycle++) {
        if (cycle <= 2) {
            dut->rst_n = 0;
            dut->enable = 1;
        } else if (cycle <= 7) {
            dut->rst_n = 1;
            dut->enable = 1;
        } else if (cycle <= 10) {
            dut->rst_n = 1;
            dut->enable = 0;
        } else if (cycle <= 14) {
            dut->rst_n = 1;
            dut->enable = 1;
        } else {
            dut->rst_n = 0;
            dut->enable = 1;
        }

        

        dut->clk = 0;
        dut->eval();
        tfp->dump(sim_time);
        sim_time++;
        


        

        dut->clk = 1;
        dut->eval();
        tfp->dump(sim_time);
        sim_time++;

        std::cout << " cycle: " << cycle << " | rst_n: " << (int)dut->rst_n << " | count: " << (uint32_t)dut->count << " | enable: " << (int)dut->enable << std::endl;


        
    }

    dut->final();
    tfp->close();
    return 0;
}