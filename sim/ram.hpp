#pragma once 

#include <vector> 
#include <cstdint>
#include <cstdio>
#include <stdexcept>

#define RAM_BASE 0x80000000
#define RAM_SIZE 1048576


class RAM {
    private:
        std::vector<uint8_t> mem;
        // std::vector<uint8_t> mem(1048576,0);


    public:
        RAM();

        uint32_t read(uint32_t addr) const;

        int write(uint32_t addr, uint32_t data, uint8_t wstrb);

        int load_bin(FILE *bin_file);

};