#include "ram.hpp"
#include <algorithm>

RAM::RAM() : mem(RAM_SIZE, 0) {}

int RAM::read(uint32_t addr, uint32_t& out_data) const {
    if (addr < RAM_BASE || addr > (RAM_BASE + RAM_SIZE - 4U)) {
        std::fprintf(stderr, "RAM read out of range: 0x%08X\n", addr);
        return -1;
    }
    if ((addr & 0x00000003U) > 0U) {
        std::fprintf(stderr, "RAM read unaligned: 0x%08X\n", addr);
        return -3;
    }
    uint32_t addr_abs = addr - RAM_BASE;
    uint32_t data_arr[4] = {mem[addr_abs], mem[addr_abs + 1], mem[addr_abs + 2], mem[addr_abs + 3]};
    out_data = (data_arr[3] << 24) | (data_arr[2] << 16) | (data_arr[1] << 8) | data_arr[0];
    return 1;
}

int RAM::write(uint32_t addr, uint32_t data, uint8_t wstrb) {
    if (addr < RAM_BASE || addr > (RAM_BASE + RAM_SIZE - 4U)) {
        std::fprintf(stderr, "RAM write out of range: 0x%08X\n", addr);
        return -1;
    }
    if ((addr & 0x00000003U) > 0U) {
        std::fprintf(stderr, "RAM write unaligned: 0x%08X\n", addr);
        return -3;
    }
    if (wstrb == 0 || (wstrb & 0b1111'0000) != 0) {
        std::fprintf(stderr, "RAM write invalid wstrb: 0x%02X at 0x%08X\n", static_cast<unsigned int>(wstrb), addr);
        return -2;
    }

    uint32_t abs_addr = addr - RAM_BASE;

    if ((wstrb & 0b0000'0001) == 0b0000'0001) {
        uint32_t data1 = (data) & 0x000000FFU;
        mem[abs_addr] = static_cast<uint8_t>(data1);
    }
    if ((wstrb & 0b0000'0010) == 0b0000'0010) {
        uint32_t data2 = (data >> 8) & 0x000000FFU;
        mem[abs_addr + 1] = static_cast<uint8_t>(data2);
    }
    if ((wstrb & 0b0000'0100) == 0b0000'0100) {
        uint32_t data3 = (data >> 16) & 0x000000FFU;
        mem[abs_addr + 2] = static_cast<uint8_t>(data3);
    }
    if ((wstrb & 0b0000'1000) == 0b0000'1000) {
        uint32_t data4 = (data >> 24) & 0x000000FFU;
        mem[abs_addr + 3] = static_cast<uint8_t>(data4);
    }

    return 1;
}

int RAM::load_bin(FILE *bin_file) {
    if (bin_file == nullptr) {
        std::fprintf(stderr, "RAM load_bin error: null file pointer\n");
        return -4;
    }

    std::fill(mem.begin(), mem.end(), uint8_t{0});

    std::size_t read_bytes = std::fread(mem.data(), 1, mem.size(), bin_file);
    if (std::ferror(bin_file) || read_bytes == 0) {
        std::fprintf(stderr, "RAM load_bin error: failed to read or empty file\n");
        return -4;
    }

    uint8_t extra = 0;
    if (std::fread(&extra, 1, 1, bin_file) == 1) {
        std::fprintf(stderr, "RAM load_bin error: file larger than %u bytes\n", RAM_SIZE);
        return -4;
    }

    return 1;
}