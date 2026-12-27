# KyteV — Makefile

# --- Configuration ---
TEST      ?= test
BUILD_DIR := build

# --- Toolchains ---
RISCV_PREFIX  := riscv64-unknown-elf-
RISCV_GCC     := $(RISCV_PREFIX)gcc
RISCV_OBJCOPY := $(RISCV_PREFIX)objcopy
RISCV_OBJDUMP := $(RISCV_PREFIX)objdump

CXX           := g++
VERILATOR     := verilator
SPIKE         := spike
PYTHON        := python3

# --- Flags ---
RISCV_CFLAGS    := -march=rv32im -mabi=ilp32 -nostdlib -T sw/link.ld
CXXFLAGS        := -std=c++17 -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Werror
VERILATOR_FLAGS := --cc --exe --build --Wall --assert --trace -j 0
SPIKE_FLAGS     := --isa=rv32im --priv=m --pc=0x80000000 -m0x80000000:0x100000 --log-commits

# --- Output Paths ---
ELF       := $(BUILD_DIR)/$(TEST).elf
BIN       := $(BUILD_DIR)/$(TEST).bin
SPIKE_LOG := $(BUILD_DIR)/$(TEST)_spike.log
RAM_BIN   := $(BUILD_DIR)/test_ram
AXI_MDIR  := $(BUILD_DIR)/obj_axi
AXI_BIN   := $(AXI_MDIR)/tb_axi_bridge

.PHONY: all sw disasm spike test-ram test-axi clean

all: test-ram test-axi spike

# Create build/ automatically when needed
$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

# --- Software (RISC-V Assembly -> ELF + Raw Binary) ---
$(ELF): sw/$(TEST).s sw/link.ld | $(BUILD_DIR)
	$(RISCV_GCC) $(RISCV_CFLAGS) $< -o $@

$(BIN): $(ELF)
	$(RISCV_OBJCOPY) -O binary $< $@

sw: $(BIN)

disasm: $(ELF)
	$(RISCV_OBJDUMP) -d -M no-aliases,numeric $(ELF)

# --- Golden Reference Model (Spike) ---
$(SPIKE_LOG): $(ELF)
	$(SPIKE) $(SPIKE_FLAGS) --log=$@ $<

spike: $(SPIKE_LOG)
	$(PYTHON) sim/diff_trace.py --dump $(SPIKE_LOG)

# --- Unit Test 1: Virtual RAM (C++) ---
$(RAM_BIN): sim/test_ram.cpp sim/ram.cpp sim/ram.hpp | $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) sim/test_ram.cpp sim/ram.cpp -o $@

test-ram: $(RAM_BIN) $(BIN)
	./$(RAM_BIN) $(BIN)

# --- Unit Test 2: AXI4-Lite Master + RAM Bridge (Verilator) ---
$(AXI_BIN): rtl/axi_lite_master.sv sim/tb_axi_bridge.cpp sim/axi_ram_bridge.cpp sim/axi_ram_bridge.hpp sim/ram.cpp sim/ram.hpp | $(BUILD_DIR)
	$(VERILATOR) $(VERILATOR_FLAGS) \
		--top-module axi_lite_master \
		--Mdir $(AXI_MDIR) \
		-CFLAGS "-std=c++17 -I$(CURDIR)/sim" \
		rtl/axi_lite_master.sv \
		sim/tb_axi_bridge.cpp sim/axi_ram_bridge.cpp sim/ram.cpp \
		-o tb_axi_bridge

test-axi: $(AXI_BIN) $(BIN)
	./$(AXI_BIN) $(BIN)

# --- Cleanup ---
clean:
	rm -rf $(BUILD_DIR) obj_dir sim/axi_bridge.vcd