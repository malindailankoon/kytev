# kyte-V

my magnum opus project. a risc v cpu that i will build to learn how different computer architecture concepts actually work in hardware. 

planning on implementing the  **RV32IM** ISA. will be verifying against the Spike simulator in Verilator. 

and will benchmark each major design on physical fpga


## Progress

Milestone 0 (testing and verification harness) is complete and tagged as `instruction-verifier-v1` ("Instruction Verifier"):
- Verilator bring-up counter and clock-driven testbench (`hello_counter.sv`, `tb_hello.cpp`).
- 1 MB byte-addressable virtual RAM model (`0x80000000`–`0x800FFFFF`) with standalone C++ unit tests (`ram.hpp`, `ram.cpp`, `test_ram.cpp`).
- AXI4-Lite bus master (`axi_lite_master.sv`) and C++ AXI4-Lite RAM bridge (`axi_ram_bridge.hpp`, `axi_ram_bridge.cpp`) verified in Verilator (`tb_axi_bridge.cpp`) across fast mode and 5 random-stall stress seeds with 0 failures and 0 AXI protocol violations.
- Golden reference verification flow using Spike commit logs (`sw/link.ld` with `tohost` halt address at `0x800FFF00`, `sw/test.s`, and `sim/diff_trace.py`).
- `Makefile` automating assembly builds, Spike trace dumps, RAM/AXI test suites, and cleanup into `build/`.

Next: Milestone 1 — building the RV32I CPU core in `rtl/`.


---

## Repository Structure

```text
kytev/
├── rtl/                     # Synthesizable SystemVerilog hardware only
│   ├── axi_lite_master.sv   # Reusable AXI4-Lite bus master
│   └── hello_counter.sv     # Milestone 0 Task 1 bring-up counter
├── sim/                     # C++ Verilator testbench, virtual RAM, Spike harness
│   ├── axi_ram_bridge.cpp   # AXI4-Lite slave bridge (fast & random-stall stress modes)
│   ├── axi_ram_bridge.hpp
│   ├── diff_trace.py        # Spike vs. KyteV commit-log comparator
│   ├── ram.cpp              # 1 MB byte-addressable virtual RAM model
│   ├── ram.hpp
│   ├── tb_axi_bridge.cpp    # Verilator testbench for axi_lite_master + AxiLiteRam
│   ├── tb_hello.cpp         # Milestone 0 Task 1 clock-driven testbench
│   └── test_ram.cpp         # Standalone C++ unit test for virtual RAM
├── sw/                      # Bare-metal RISC-V assembly & linker script
│   ├── link.ld              # Memory map (0x80000000) and tohost halt symbol (0x800FFF00)
│   └── test.s               # Smoke test assembly program
├── docs/                    # Architecture notes, bug log, and benchmark data
├── fpga/                    # (Planned) Board-specific constraints and DRAM IP wrappers
├── Makefile                 # Builds software, Spike golden logs, and simulation tests
├── .gitignore               # Ignores build/, obj_dir/, *.vcd, *.fst, and compiled binaries
└── README.md
```

## Development Environment & Tool Setup

All simulation, compilation, and verification runs inside **WSL2 (Ubuntu)** stored on the native Linux filesystem (`~/kytev`). VS Code runs on Windows connected via the **WSL** extension.

### 1. Core Build Tools, Verilator & GTKWave

```bash
sudo apt update
sudo apt install -y build-essential git make python3 python3-pip python3-venv verilator gtkwave
```

### 2. RISC-V Bare-Metal Compiler Toolchain

Targets 32-bit `RV32IM` using `-march=rv32im -mabi=ilp32`.

```bash
sudo apt install -y gcc-riscv64-unknown-elf picolibc-riscv64-unknown-elf
```

### 3. Spike (`riscv-isa-sim`) Reference Simulator & C++ Library

Builds both the `spike` binary and `/usr/local/lib/libriscv.so` for lock-step co-simulation.

```bash
sudo apt install -y device-tree-compiler libboost-regex-dev libboost-system-dev
mkdir -p ~/tools && cd ~/tools
git clone [https://github.com/riscv-software-src/riscv-isa-sim.git](https://github.com/riscv-software-src/riscv-isa-sim.git)
cd riscv-isa-sim
git submodule update --init --recursive
mkdir build && cd build
../configure --prefix=/usr/local
make -j$(nproc)
sudo make install
sudo ldconfig
```

### 4. Verify Tool Installation

```bash
verilator --version
g++ --version
gtkwave --version
riscv64-unknown-elf-gcc --version
spike --help
ls /usr/local/lib/libriscv.so
```

---

## Common Commands

### Build & Run via Makefile

| Command | What It Does |
| :--- | :--- |
| `make sw` | Assembles `sw/test.s` into `build/test.elf` and `build/test.bin` |
| `make disasm` | Prints the clean RISC-V disassembly of `build/test.elf` |
| `make spike` | Runs Spike on `build/test.elf` and dumps the golden commits |
| `make test-ram` | Compiles and runs `build/test_ram` against `build/test.bin` |
| `make test-axi` | Builds Verilator into `build/obj_axi/` and runs `tb_axi_bridge` |
| `make` (or `make all`) | Runs `test-ram`, `test-axi`, and `spike` in one go |
| `make clean` | Wipes `build/`, old `obj_dir/`, and `sim/axi_bridge.vcd` |
| `make spike TEST=add_test` | Runs any future `sw/add_test.s` without editing the `Makefile` |

```bash
# Inspect AXI bridge waveforms in GTKWave after make test-axi
gtkwave sim/axi_bridge.vcd
```



### Git Workflow

```bash
# Check modified and untracked files before committing
git status

# Stage specific files, commit, and push to GitHub (via SSH)
git add rtl/ sim/ sw/ docs/ Makefile README.md
git commit -m "Describe the milestone or fix"
git push
```



## AI Usage Disclosure

This project uses **Google Gemini** as a technical supervisor, code reviewer, and tooling assistant. **All SystemVerilog CPU core RTL (`rtl/`) is intended to be 100% hand-written by me**, while AI assistance is used for verification tooling, bus/harness bring-up, design feedback, and documentation.

- **Project Motivation & Microarchitecture (Author):** The goal of KyteV—incrementally building a processor from scratch to understand caches, branch prediction, and superscalar execution in real hardware rather than abstract block diagrams, and quantitatively benchmarking each addition—is my own.
- **Hardware RTL (`rtl/`):** All future CPU core RTL will be designed, written, and debugged by me, with AI used for critiquing architectural decisions, reviewing finished RTL, and answering conceptual questions. For the Milestone 0 bus infrastructure module `rtl/axi_lite_master.sv`, I drafted the initial 5-state FSM myself and used AI to fix protocol/reset bugs and complete the remaining write-channel states.
- **Simulation, Verification & Build Tooling (`sim/`, `sw/`, `Makefile`):** Because this is my first Verilator/Spike verification environment, AI advised on the initial ISA scope (`RV32IM + Zicsr`), toolchain selection, and Milestone 0 harness specifications. I drafted the initial virtual RAM model (`ram.hpp`/`ram.cpp`) and smoke test (`sw/test.s`) myself, while AI provided bounds-checking/file-loading patches for `ram.hpp`/`ram.cpp` and generated the Milestone 0 verification boilerplate: `sim/axi_ram_bridge.hpp`, `sim/axi_ram_bridge.cpp`, `sim/tb_axi_bridge.cpp`, `sim/diff_trace.py`, `sw/link.ld`, `Makefile`, and `.gitignore`.
- **Documentation:** AI assists with polishing and formatting non-technical documentation boilerplate (such as sections of this README).