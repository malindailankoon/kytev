#include "Vaxi_lite_master.h"
#include "verilated.h"
#include "verilated_vcd_c.h"
#include "axi_ram_bridge.hpp"
#include "ram.hpp"

#include <cstdint>
#include <cstdio>
#include <random>

struct TxResult {
    uint32_t rdata = 0;
    bool     err   = false;
};

static void check(bool condition, const char* label, int& failures) {
    if (condition) {
        std::printf("[PASS] %s\n", label);
    } else {
        std::printf("[FAIL] %s\n", label);
        failures++;
    }
}

static AxiMasterToSlave sample_m2s(const Vaxi_lite_master& dut) {
    AxiMasterToSlave m2s{};
    m2s.araddr  = dut.araddr;
    m2s.arvalid = dut.arvalid;
    m2s.rready  = dut.rready;
    m2s.awaddr  = dut.awaddr;
    m2s.awvalid = dut.awvalid;
    m2s.wdata   = dut.wdata;
    m2s.wstrb   = dut.wstrb;
    m2s.wvalid  = dut.wvalid;
    m2s.bready  = dut.bready;
    return m2s;
}

static void apply_s2m(Vaxi_lite_master& dut, const AxiSlaveToMaster& s2m) {
    dut.arready = s2m.arready;
    dut.rdata   = s2m.rdata;
    dut.rresp   = s2m.rresp;
    dut.rvalid  = s2m.rvalid;
    dut.awready = s2m.awready;
    dut.wready  = s2m.wready;
    dut.bresp   = s2m.bresp;
    dut.bvalid  = s2m.bvalid;
}

static void step_cycle(Vaxi_lite_master& dut, AxiLiteRam& bridge,
                       VerilatedVcdC* tfp, uint64_t& sim_time, bool rstn) {
    // 1. Sample DUT outputs BEFORE the rising clock edge
    dut.rstn = rstn ? 1U : 0U;
    dut.eval();
    AxiMasterToSlave m2s = sample_m2s(dut);

    // 2. Rising edge: DUT latches current s2m inputs
    dut.clk = 1;
    dut.eval();

    // 3. Advance C++ bridge using pre-edge m2s, then apply next-cycle s2m
    AxiSlaveToMaster s2m{};
    bridge.tick(m2s, s2m, rstn);
    apply_s2m(dut, s2m);
    dut.eval();
    if (tfp != nullptr) tfp->dump(sim_time);
    sim_time += 5;

    // 4. Falling edge
    dut.clk = 0;
    dut.eval();
    if (tfp != nullptr) tfp->dump(sim_time);
    sim_time += 5;
}

static void reset_system(Vaxi_lite_master& dut, AxiLiteRam& bridge,
                         VerilatedVcdC* tfp, uint64_t& sim_time) {
    dut.req_valid = 0;
    dut.req_we    = 0;
    dut.req_addr  = 0;
    dut.req_wdata = 0;
    dut.req_wstrb = 0;

    for (int i = 0; i < 3; i++) {
        step_cycle(dut, bridge, tfp, sim_time, false);
    }
    step_cycle(dut, bridge, tfp, sim_time, true);
}

static TxResult do_transaction(Vaxi_lite_master& dut, AxiLiteRam& bridge,
                               VerilatedVcdC* tfp, uint64_t& sim_time,
                               bool we, uint32_t addr, uint32_t wdata, uint8_t wstrb,
                               int max_cycles, bool& timed_out) {
    TxResult res{};
    timed_out = false;

    int wait = 0;
    while (dut.req_ready == 0) {
        if (wait++ >= max_cycles) {
            timed_out = true;
            return res;
        }
        step_cycle(dut, bridge, tfp, sim_time, true);
    }

    // Drive request while req_ready == 1
    dut.req_valid = 1;
    dut.req_we    = we ? 1U : 0U;
    dut.req_addr  = addr;
    dut.req_wdata = wdata;
    dut.req_wstrb = wstrb;

    step_cycle(dut, bridge, tfp, sim_time, true);

    // Clear request right after acceptance
    dut.req_valid = 0;
    dut.req_we    = 0;
    dut.req_addr  = 0;
    dut.req_wdata = 0;
    dut.req_wstrb = 0;

    wait = 0;
    while (dut.resp_valid == 0) {
        if (wait++ >= max_cycles) {
            timed_out = true;
            return res;
        }
        step_cycle(dut, bridge, tfp, sim_time, true);
    }

    res.rdata = dut.resp_rdata;
    res.err   = (dut.resp_err != 0);
    return res;
}

static int run_suite(const char* mode_name, const char* bin_path, bool stall_mode,
                     uint32_t seed, Vaxi_lite_master& dut, VerilatedVcdC* tfp,
                     uint64_t& sim_time) {
    std::printf("\n=== %s (seed=%u) ===\n", mode_name, static_cast<unsigned int>(seed));
    int failures = 0;

    RAM ram;
    FILE* fp = std::fopen(bin_path, "rb");
    if (fp == nullptr || ram.load_bin(fp) != 1) {
        std::fprintf(stderr, "Failed to load binary: %s\n", bin_path);
        if (fp != nullptr) std::fclose(fp);
        return 1;
    }
    std::fclose(fp);

    AxiLiteRam bridge(ram, stall_mode, seed);
    reset_system(dut, bridge, tfp, sim_time);

    constexpr int MAX_CYCLES = 200;
    bool to = false;
    TxResult r{};

    // 1. Read instructions from sw/test.bin
    r = do_transaction(dut, bridge, tfp, sim_time, false, 0x80000000U, 0U, 0U, MAX_CYCLES, to);
    check(!to && !r.err && r.rdata == 0x00500E13U, "Read 0x80000000 == 0x00500E13", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, false, 0x80000004U, 0U, 0U, MAX_CYCLES, to);
    check(!to && !r.err && r.rdata == 0x00900E93U, "Read 0x80000004 == 0x00900E93", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, false, 0x80000008U, 0U, 0U, MAX_CYCLES, to);
    check(!to && !r.err && r.rdata == 0x01DE0F33U, "Read 0x80000008 == 0x01DE0F33", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, false, 0x8000000CU, 0U, 0U, MAX_CYCLES, to);
    check(!to && !r.err && r.rdata == 0x00000000U, "Read 0x8000000C == 0x00000000", failures);

    // 2. Full-word write + partial writes + read-back
    r = do_transaction(dut, bridge, tfp, sim_time, true, 0x80000100U, 0x11223344U, 0b1111U, MAX_CYCLES, to);
    check(!to && !r.err, "Full-word write 0x11223344 at 0x80000100", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, true, 0x80000100U, 0x00AA0000U, 0b0100U, MAX_CYCLES, to);
    check(!to && !r.err, "Partial byte write (wstrb=0100) 0xAA", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, false, 0x80000100U, 0U, 0U, MAX_CYCLES, to);
    check(!to && !r.err && r.rdata == 0x11AA3344U, "Read-back 0x80000100 == 0x11AA3344", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, true, 0x80000100U, 0x0000BEEFU, 0b0011U, MAX_CYCLES, to);
    check(!to && !r.err, "Half-word write (wstrb=0011) 0xBEEF", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, false, 0x80000100U, 0U, 0U, MAX_CYCLES, to);
    check(!to && !r.err && r.rdata == 0x11AABEEFU, "Read-back 0x80000100 == 0x11AABEEF", failures);

    // 3. Last valid word boundary
    r = do_transaction(dut, bridge, tfp, sim_time, true, 0x800FFFFCU, 0xCAFEBABEU, 0b1111U, MAX_CYCLES, to);
    check(!to && !r.err, "Write last valid word 0x800FFFFC", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, false, 0x800FFFFCU, 0U, 0U, MAX_CYCLES, to);
    check(!to && !r.err && r.rdata == 0xCAFEBABEU, "Read last valid word == 0xCAFEBABE", failures);

    // 4. Error responses (SLVERR) + recovery
    r = do_transaction(dut, bridge, tfp, sim_time, false, 0x7FFFFFFCU, 0U, 0U, MAX_CYCLES, to);
    check(!to && r.err, "SLVERR on out-of-bounds read 0x7FFFFFFC", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, false, 0xFFFFFFFCU, 0U, 0U, MAX_CYCLES, to);
    check(!to && r.err, "SLVERR on wrap-around read 0xFFFFFFFC", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, true, 0x80100000U, 0x12345678U, 0b1111U, MAX_CYCLES, to);
    check(!to && r.err, "SLVERR on out-of-bounds write 0x80100000", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, false, 0x80000002U, 0U, 0U, MAX_CYCLES, to);
    check(!to && r.err, "SLVERR on unaligned read 0x80000002", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, true, 0x80000100U, 0x99999999U, 0b0000U, MAX_CYCLES, to);
    check(!to && r.err, "SLVERR on invalid wstrb=0000", failures);

    r = do_transaction(dut, bridge, tfp, sim_time, false, 0x80000100U, 0U, 0U, MAX_CYCLES, to);
    check(!to && !r.err && r.rdata == 0x11AABEEFU, "FSM recovers cleanly after SLVERR", failures);

    // 5. Random back-to-back word writes and reads in stress mode
    if (stall_mode) {
        std::mt19937 fuzz(seed + 100U);
        bool fuzz_ok = true;
        for (uint32_t i = 0; i < 20U; i++) {
            uint32_t addr = 0x80001000U + (i * 4U);
            uint32_t data = fuzz();
            r = do_transaction(dut, bridge, tfp, sim_time, true, addr, data, 0b1111U, MAX_CYCLES, to);
            if (to || r.err) { fuzz_ok = false; break; }
            r = do_transaction(dut, bridge, tfp, sim_time, false, addr, 0U, 0U, MAX_CYCLES, to);
            if (to || r.err || r.rdata != data) { fuzz_ok = false; break; }
        }
        check(fuzz_ok, "20 random write/read-back fuzz pairs", failures);
    }

    // Confirm resp_valid drops back to 0 on the idle cycle after a transaction
    step_cycle(dut, bridge, tfp, sim_time, true);
    check(dut.resp_valid == 0, "resp_valid pulses for 1 cycle only", failures);

    check(!bridge.has_protocol_error(), "Zero AXI protocol violations", failures);
    return failures;
}

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Verilated::traceEverOn(true);

    const char* bin_path = (argc > 1) ? argv[1] : "sw/test.bin";

    Vaxi_lite_master dut;
    dut.clk = 0;
    dut.rstn = 0;
    apply_s2m(dut, AxiSlaveToMaster{});

    VerilatedVcdC tfp;
    dut.trace(&tfp, 99);
    tfp.open("sim/axi_bridge.vcd");

    uint64_t sim_time = 0;
    int total_failures = 0;

    // Fast mode (no stalls) — traced to VCD
    total_failures += run_suite("FAST MODE", bin_path, false, 0U, dut, &tfp, sim_time);

    // Stress mode seed 1 — also traced to VCD so you can inspect random stalls in GTKWave
    total_failures += run_suite("STRESS MODE", bin_path, true, 1U, dut, &tfp, sim_time);

    // Additional stress seeds without bloating the VCD file
    for (uint32_t seed = 2U; seed <= 5U; seed++) {
        total_failures += run_suite("STRESS MODE", bin_path, true, seed, dut, nullptr, sim_time);
    }

    tfp.close();
    dut.final();

    std::printf("\nTotal failures across all suites: %d\n", total_failures);
    std::printf("Waveform saved to: sim/axi_bridge.vcd\n");
    return (total_failures == 0) ? 0 : 1;
}