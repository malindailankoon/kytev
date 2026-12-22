#include "ram.hpp"
#include <cstdint>
#include <cstdio>
#include <vector>

static void check(bool condition, const char* test_name, int& failures) {
    if (condition) {
        std::printf("[PASS] %s\n", test_name);
    } else {
        std::printf("[FAIL] %s\n", test_name);
        failures++;
    }
}

int main(int argc, char** argv) {
    int failures = 0;
    RAM ram;
    uint32_t val = 0;

    // 1. Full-word write & read at first and last valid addresses
    const uint32_t first_addr = RAM_BASE;
    const uint32_t last_addr  = RAM_BASE + RAM_SIZE - 4U;

    check(ram.write(first_addr, 0xDEADBEEFU, 0b0000'1111) == 1, "Write first valid word", failures);
    check(ram.read(first_addr, val) == 1 && val == 0xDEADBEEFU, "Read first valid word", failures);

    check(ram.write(last_addr, 0xCAFEBABEU, 0b0000'1111) == 1, "Write last valid word (0x800FFFFC)", failures);
    check(ram.read(last_addr, val) == 1 && val == 0xCAFEBABEU, "Read last valid word (0x800FFFFC)", failures);

    // 2. Partial wstrb writes (proves little-endian layout and untouched neighbor bytes)
    const uint32_t mask_addr = RAM_BASE + 0x10U;
    check(ram.write(mask_addr, 0x11223344U, 0b0000'1111) == 1, "Init word for wstrb tests", failures);

    check(ram.write(mask_addr, 0x000000AAU, 0b0000'0001) == 1, "wstrb 0001 (byte 0)", failures);
    check(ram.read(mask_addr, val) == 1 && val == 0x112233AAU, "Verify byte 0 -> 0x112233AA", failures);

    check(ram.write(mask_addr, 0x0000BB00U, 0b0000'0010) == 1, "wstrb 0010 (byte 1)", failures);
    check(ram.read(mask_addr, val) == 1 && val == 0x1122BBAAU, "Verify byte 1 -> 0x1122BBAA", failures);

    check(ram.write(mask_addr, 0xCCDD0000U, 0b0000'1100) == 1, "wstrb 1100 (upper half-word)", failures);
    check(ram.read(mask_addr, val) == 1 && val == 0xCCDDBBAAU, "Verify upper half -> 0xCCDDBBAA", failures);

    check(ram.write(mask_addr, 0x0000EEFFU, 0b0000'0011) == 1, "wstrb 0011 (lower half-word)", failures);
    check(ram.read(mask_addr, val) == 1 && val == 0xCCDDEEFFU, "Verify lower half -> 0xCCDDEEFF", failures);

    // 3. Invalid wstrb values must fail without modifying RAM
    check(ram.write(mask_addr, 0x99999999U, 0b0000'0000) == -2, "Reject wstrb = 0000", failures);
    check(ram.write(mask_addr, 0x99999999U, 0b0001'1111) == -2, "Reject wstrb with upper bit set", failures);
    check(ram.read(mask_addr, val) == 1 && val == 0xCCDDEEFFU, "RAM unchanged after invalid wstrb", failures);

    // 4. Out-of-bounds checks (including 0xFFFFFFFC wrap-around trap)
    check(ram.read(RAM_BASE - 4U, val) == -1,           "Reject read below base (0x7FFFFFFC)", failures);
    check(ram.write(0x00000000U, 0U, 0b0000'1111) == -1,"Reject write at 0x00000000", failures);
    check(ram.read(RAM_BASE + RAM_SIZE, val) == -1,     "Reject read at end (0x80100000)", failures);
    check(ram.read(RAM_BASE + RAM_SIZE - 3U, val) == -1,"Reject read spilling past end (0x800FFFFD)", failures);
    check(ram.read(0xFFFFFFFCU, val) == -1,             "Reject read wrap-around (0xFFFFFFFC)", failures);
    check(ram.write(0xFFFFFFFCU, 0U, 0b0000'1111) == -1,"Reject write wrap-around (0xFFFFFFFC)", failures);

    // 5. Unaligned in-bounds checks
    check(ram.read(RAM_BASE + 1U, val) == -3,           "Reject unaligned read (+1)", failures);
    check(ram.read(RAM_BASE + 2U, val) == -3,           "Reject unaligned read (+2)", failures);
    check(ram.write(RAM_BASE + 3U, 0U, 0b0000'1111) == -3, "Reject unaligned write (+3)", failures);

    // 6. load_bin() tests (null pointer, normal small binary, oversized binary)
    check(ram.load_bin(nullptr) == -4, "Reject nullptr in load_bin", failures);

    // Create a small 8-byte little-endian binary: 0x00500093 and 0x00A00113
    const char* tmp_small = "/tmp/kytev_test_small.bin";
    FILE* fp = std::fopen(tmp_small, "wb");
    const uint8_t sample_bytes[8] = {0x93, 0x00, 0x50, 0x00, 0x13, 0x01, 0xA0, 0x00};
    check(fp != nullptr && std::fwrite(sample_bytes, 1, 8, fp) == 8, "Create temp small .bin", failures);
    if (fp != nullptr) std::fclose(fp);

    fp = std::fopen(tmp_small, "rb");
    check(ram.load_bin(fp) == 1, "load_bin accepts normal small .bin", failures);
    if (fp != nullptr) std::fclose(fp);
    std::remove(tmp_small);

    check(ram.read(RAM_BASE, val) == 1 && val == 0x00500093U,      "Verify loaded word 0 == 0x00500093", failures);
    check(ram.read(RAM_BASE + 4U, val) == 1 && val == 0x00A00113U, "Verify loaded word 1 == 0x00A00113", failures);
    check(ram.read(mask_addr, val) == 1 && val == 0x00000000U,     "Verify old RAM data wiped to 0", failures);

    // Oversized binary (RAM_SIZE + 1 bytes) must be rejected
    const char* tmp_big = "/tmp/kytev_test_big.bin";
    std::vector<uint8_t> big_buf(RAM_SIZE + 1U, 0xAAU);
    fp = std::fopen(tmp_big, "wb");
    check(fp != nullptr && std::fwrite(big_buf.data(), 1, big_buf.size(), fp) == big_buf.size(),
          "Create temp oversized .bin", failures);
    if (fp != nullptr) std::fclose(fp);

    fp = std::fopen(tmp_big, "rb");
    check(ram.load_bin(fp) == -4, "load_bin rejects file > 1 MB", failures);
    if (fp != nullptr) std::fclose(fp);
    std::remove(tmp_big);

    // 7. Optional: load a real RISC-V .bin passed on the command line (e.g., ./test_ram sw/test.bin)
    if (argc > 1) {
        FILE* user_fp = std::fopen(argv[1], "rb");
        check(ram.load_bin(user_fp) == 1, "load_bin on user-provided .bin", failures);
        if (user_fp != nullptr) std::fclose(user_fp);

        std::printf("\nFirst 4 words loaded from %s:\n", argv[1]);
        for (uint32_t i = 0; i < 4U; i++) {
            uint32_t addr = RAM_BASE + (i * 4U);
            if (ram.read(addr, val) == 1) {
                std::printf("  0x%08X: 0x%08X\n", static_cast<unsigned int>(addr), static_cast<unsigned int>(val));
            }
        }
    }

    std::printf("\nResult: %d failure(s)\n", failures);
    return (failures == 0) ? 0 : 1;
}