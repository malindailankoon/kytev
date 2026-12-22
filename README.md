# kyte-V

my magnum opes project. a risc v cpu that i will build to learn how different computer architecture concepts actually work in hardware. 

planning on implementing the  **RV32IM** ISA. will be verifying against the Spike simulator in Verilator. 

and will benchmark each major design on physical fpga


## Progress

currently working on making the testing harness. got verilator setup and ran a basic testbench. 

need to make the virtual ram and the axi bus between the dut and the ram.


---

## Repository Structure

```text
kytev/
├── rtl/                 # Synthesizable SystemVerilog hardware only
│   └── hello_counter.sv # Milestone 0 Task 1 bring-up counter
├── sim/                 # C++ Verilator testbench, virtual RAM, Spike harness
│   └── tb_hello.cpp     # Milestone 0 Task 1 clock-driven testbench
├── docs/                # Architecture notes, bug log, and benchmark data
├── sw/                  # (Planned) Bare-metal RISC-V assembly & C benchmarks
├── fpga/                # (Planned) Board-specific constraints and DRAM IP wrappers
├── .gitignore           # Ignores obj_dir/, *.vcd, *.fst, and compiled binaries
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

### Build & Run Simulation (Task 1)

```bash
# Translate SystemVerilog to C++, compile with testbench, enable all warnings and VCD tracing
verilator -Wall --cc --exe --build --trace -j 0 sim/tb_hello.cpp rtl/hello_counter.sv

# Run the compiled simulation binary
./obj_dir/Vhello_counter

# Inspect waveforms in GTKWave
gtkwave hello.vcd
```

### Clean Generated Build Artifacts

```bash
rm -rf obj_dir *.vcd *.fst
```



### Git Workflow

```bash
# Check modified and untracked files before committing
git status

# Stage specific files, commit, and push to GitHub (via SSH)
git add rtl/ sim/ docs/ README.md
git commit -m "Describe the milestone or fix"
git push
```



## AI Usage Disclosure

This project uses **Google Gemini** as a technical supervisor, code reviewer, and tooling assistant. **All SystemVerilog processor RTL (`rtl/`) in this repository is 100% hand-written by me**, while AI assistance is limited to verification tooling, design feedback, and documentation.

* **Project Motivation & Microarchitecture (Author):** The goal of KyteV—incrementally building a processor from scratch to understand caches, branch prediction, and superscalar execution in real hardware rather than abstract block diagrams, and quantitatively benchmarking each addition—is my own.
* **Hardware RTL (`rtl/`):** All synthesizable SystemVerilog is designed, written, and debugged by me. AI is used strictly for critiquing architectural decisions, reviewing finished RTL, and answering conceptual questions—never for generating hardware code.
* **Simulation & Verification Tooling (`sim/`):** Because this is my first Verilator/Spike co-simulation environment, AI advised on the initial ISA scope (`RV32IM + Zicsr`), toolchain selection, and Milestone 0 harness specifications. I draft the C++ testbench and memory components myself and use targeted AI-assisted patches and extensions on non-RTL harness code (such as bounds-checking and file-loading fixes in `ram.hpp`/`ram.cpp`) to avoid stalling on C++ boilerplate and keep engineering effort focused on CPU architecture.
* **Documentation:** AI assists with polishing and formatting non-technical documentation boilerplate (such as sections of this README).