#pragma once 

#include <vector> 
#include <cstdint>


class RAM {
    private:
        std::vector<uint8_t> mem;
        // std::vector<uint8_t> mem(1048576,0);

    public:
        RAM(std::vector<uint8_t>& init_vals);

        uint32_t read(uint32_t addr);

        void write(uint32_t addr, uint32_t data, uint8_t wstrb);
};