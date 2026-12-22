#include "ram.hpp"



RAM::RAM() : mem(RAM_SIZE, 0) {}

uint32_t RAM::read(uint32_t addr) const {
    if (addr < RAM_BASE || (addr+4)>RAM_BASE+RAM_SIZE) {
        throw std::out_of_range("error: ram address out of range");
    }
    if ((addr&0x00000003) > 0) {
        throw std::invalid_argument("error: address cannot have byte offsets");
    }
    uint32_t addr_abs = addr - RAM_BASE;
    uint32_t data_arr[4] = {mem[addr_abs], mem[addr_abs+1], mem[addr_abs+2], mem[addr_abs+3]};
    uint32_t out_data = data_arr[3]<<24 | data_arr[2]<<16 | data_arr[1]<<8 | data_arr[0];
    return out_data;
}


int RAM::write(uint32_t addr, uint32_t data, uint8_t wstrb) {

    if (addr < RAM_BASE || (addr+4)>RAM_BASE+RAM_SIZE) {
        return -1;
    }
    if ((addr&0x00000003) > 0) {
        return -3;
    }
    uint32_t abs_addr =  addr - RAM_BASE;

    if ((wstrb & 0b0000'0001) == 0b0000'0001) {
        uint32_t data1 = (data) & 0X000000FF;
        mem[abs_addr] = static_cast<uint8_t>(data1);
    }
    if ((wstrb & 0b0000'0010) == 0b0000'0010) {
        uint32_t data2 = (data>>8) & 0X000000FF;
        mem[abs_addr+1] = static_cast<uint8_t>(data2);
    }
    if ((wstrb & 0b0000'0100) == 0b0000'0100) {
        uint32_t data3 = (data>>16) & 0X000000FF;
        mem[abs_addr+2] = static_cast<uint8_t>(data3);
    }
    if ((wstrb & 0b0000'1000) == 0b0000'1000) {
        uint32_t data4 = (data>>24) & 0X000000FF;
        mem[abs_addr+3] = static_cast<uint8_t>(data4);
    }
    else {
        return -2;
    }
    
    
    return 1;
}


int RAM::load_bin(FILE *bin_file) {
    std::size_t read_bytes = std::fread(RAM::mem.data(), 1, RAM::mem.size(), bin_file);
    if (read_bytes == RAM_SIZE) {
        return 1;
    }
    else {
        return -4;
    }
}


