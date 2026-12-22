#pragma once

#include <vector>
#include <cstdint>
#include <cstdio>

#define RAM_BASE 0x80000000U
#define RAM_SIZE 1048576U

class RAM {
    private:
        std::vector<uint8_t> mem;

    public:
        RAM();

        int read(uint32_t addr, uint32_t& out_data) const;

        int write(uint32_t addr, uint32_t data, uint8_t wstrb);

        int load_bin(FILE *bin_file);
};