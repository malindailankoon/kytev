#include "ram.hpp"



RAM::RAM(std::vector<uint8_t>& init_vals) : mem(init_vals) {}

uint32_t RAM::read(uint32_t addr) {
    uint32_t addr_abs = addr - 0x8000'0000;
    uint32_t data_arr[4] = {mem[addr_abs], mem[addr_abs+1], mem[addr_abs+2], mem[addr_abs+3]};
    uint32_t out_data = data_arr[3]<<24 | data_arr[2]<<16 | data_arr[1]<<8 | data_arr[0];
    return out_data;
}


void RAM::write(uint32_t addr, uint32_t data, uint8_t wstrb) {
    uint32_t abs_addr =  addr - 0x8000'0000;
    if (wstrb == 0b0000'1111) {
        uint32_t data1_32 = (data>>24) & 0X000000FF;
        uint32_t data2_32 = (data>>16) & 0X000000FF;
        uint32_t data3_32 = (data>>8) & 0X000000FF;
        uint32_t data4_32 = (data) & 0X000000FF;

        mem[abs_addr] =  static_cast<uint8_t>(data4_32);
        mem[abs_addr+1] =  static_cast<uint8_t>(data3_32);
        mem[abs_addr+2] =  static_cast<uint8_t>(data2_32);
        mem[abs_addr+3] =  static_cast<uint8_t>(data1_32);
        
    }
    else if (wstrb == 0b0000'0011) {
        uint32_t data11 = (data>>8) & 0X000000FF;
        uint32_t data12 = (data) & 0X000000FF;

        mem[abs_addr] = static_cast<uint8_t>(data12);
        mem[abs_addr+1] = static_cast<uint8_t>(data11);
    }
    else if (wstrb == 0b0000'1100) {
        uint32_t data21 = (data>>24) & 0X000000FF;
        uint32_t data22 = (data>>16) & 0X000000FF;

        mem[abs_addr+2] = static_cast<uint8_t>(data22);
        mem[abs_addr+3] = static_cast<uint8_t>(data21);
    }
    else if (wstrb == 0b0000'0001) {
        uint32_t data31 = (data) & 0X000000FF;

        mem[abs_addr] = static_cast<uint8_t>(data31);
    }
    else if (wstrb == 0b0000'0010) {
        uint32_t data41 = (data>>8) & 0X000000FF;

        mem[abs_addr+1] = static_cast<uint8_t>(data41);
    }
    else if (wstrb == 0b0000'0100) {
        uint32_t data51 = (data>>16) & 0X000000FF;

        mem[abs_addr+2] = static_cast<uint8_t>(data51);
    }
    else if (wstrb == 0b0000'1000) {
        uint32_t data61 = (data>>24) & 0X000000FF;

        mem[abs_addr+3] = static_cast<uint8_t>(data61);
    }
}

