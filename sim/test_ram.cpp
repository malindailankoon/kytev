#include <cstdint>
#include <iostream>
#include <stdexcept>
#include "ram.hpp"

int main() {
    // create a ram object
    RAM ram;

    //TEST 1: write to a valid ram locations
    uint32_t addr11 = RAM_BASE;
    uint32_t addr12 = RAM_BASE+RAM_SIZE-4;
    uint32_t data11 = 0XDEADBEEF;

    int x = ram.write(addr11, data11, 0b0000'1111); 
    if (x < 0) {
        std::cout << "Error in TEST 1.1: code = " << x << std::endl;
    }
    else {
        std::cout << "test 1.1 pass" << std::endl;
    }

    int y = ram.write(addr12, data11, 0b0000'1111); 
    if (x < 0) {
        std::cout << "Error in TEST 1.2: code = " << y << std::endl;
    }
    else {
        std::cout << "test 1.2 pass" << std::endl;
    }

    // read from that ram location
    try {
        uint32_t val = ram.read(addr11);
        if (val == data11) {
            std::cout << "test 2.1 pass" << std::endl;
        }
        else {
            std::cout << "test 2.1 failed: read value = " << val << ", expected = 0xDEADBEEF " << std::endl;
        }
    } catch (std::out_of_range& err) {
        std::cout << "error in test 2.1: " << err.what() << std::endl;
    }

    try {
        uint32_t val = ram.read(addr12);
        if (val == data11) {
            std::cout << "test 2.2 pass" << std::endl;
        }
        else {
            std::cout << "test 2.2 failed: read value = " << val << ", expected = 0xDEADBEEF " << std::endl;
        }
    } catch (std::out_of_range& err) {
        std::cout << "error in test 2.2: " << err.what() << std::endl;
    }

    std::cout << "tests done" << std::endl;

    // read to invalid locations


    // write to invalid locations


    // do different type of writes


    return 0;
}