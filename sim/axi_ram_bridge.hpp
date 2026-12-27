#pragma once

#include "ram.hpp"
#include <cstdint>
#include <random>

struct AxiMasterToSlave {
    uint32_t araddr  = 0;
    uint8_t  arvalid = 0;
    uint8_t  rready  = 0;

    uint32_t awaddr  = 0;
    uint8_t  awvalid = 0;
    uint32_t wdata   = 0;
    uint8_t  wstrb   = 0;
    uint8_t  wvalid  = 0;
    uint8_t  bready  = 0;
};

struct AxiSlaveToMaster {
    uint8_t  arready = 0;

    uint32_t rdata   = 0;
    uint8_t  rresp   = 0;
    uint8_t  rvalid  = 0;

    uint8_t  awready = 0;
    uint8_t  wready  = 0;

    uint8_t  bresp   = 0;
    uint8_t  bvalid  = 0;
};

class AxiLiteRam {
    private:
        RAM& ram_;
        bool stall_mode_;
        std::mt19937 rng_;
        bool protocol_error_;

        // Read channel state
        bool     r_busy_;
        uint32_t r_addr_latched_;
        int      r_latency_;
        bool     r_resp_valid_;
        uint32_t r_data_;
        uint8_t  r_resp_;
        bool     ar_ready_;

        // Write channel state
        bool     aw_latched_;
        bool     w_latched_;
        uint32_t aw_addr_latched_;
        uint32_t w_data_latched_;
        uint8_t  w_strb_latched_;
        bool     b_busy_;
        int      w_latency_;
        bool     b_resp_valid_;
        uint8_t  b_resp_;
        bool     aw_ready_;
        bool     w_ready_;

        // Previous-cycle snapshots for AXI stability checks
        bool     prev_ar_stalled_;
        uint32_t prev_araddr_;
        bool     prev_aw_stalled_;
        uint32_t prev_awaddr_;
        bool     prev_w_stalled_;
        uint32_t prev_wdata_;
        uint8_t  prev_wstrb_;

        int  next_delay();
        bool next_ready();
        void reset_state();

    public:
        AxiLiteRam(RAM& ram, bool stall_mode, uint32_t seed);

        // Call once per rising clock edge using signals sampled BEFORE the edge
        void tick(const AxiMasterToSlave& in, AxiSlaveToMaster& out, bool rstn);

        bool has_protocol_error() const;
};