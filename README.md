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

This project uses **Google Gemini (Neon)** strictly as a technical supervisor and code reviewer—not as a code generator. **All SystemVerilog RTL and C++ simulation code in this repository is hand-written by me.**

* **Project Motivation (Author):** The core goal of KyteV—building an incremental processor from scratch to understand how caches, branch prediction, and superscalar execution work in real hardware rather than abstract block diagrams, and quantitatively benchmarking each addition—is my own.
* **Initial Setup & Tooling (AI-Advised):** Because this is my first time building a Verilator/Spike co-simulation environment and bare-metal RISC-V workflow, AI advised on the initial ISA scope (`RV32IM + Zicsr`), verification harness structure, and toolchain selection.
* **Current Workflow (Bring-Up Phase):** While learning the verification infrastructure, AI provides plain-English behavioral specifications without code. I propose the implementation plan, write and debug all code myself, and use AI strictly for code review and catching hardware or verification bugs.
* **Target Workflow (Independent Phase):** Once the harness is complete, I will make all architectural and implementation decisions independently—limiting AI usage to critiquing my designs, reviewing finished code, answering conceptual questions, and formatting non-technical documentation boilerplate (such as sections of this README).