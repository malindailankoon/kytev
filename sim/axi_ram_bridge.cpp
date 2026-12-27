#include "axi_ram_bridge.hpp"
#include <cstdio>

AxiLiteRam::AxiLiteRam(RAM& ram, bool stall_mode, uint32_t seed)
    : ram_(ram),
      stall_mode_(stall_mode),
      rng_(seed),
      protocol_error_(false),
      r_busy_(false),
      r_addr_latched_(0),
      r_latency_(0),
      r_resp_valid_(false),
      r_data_(0),
      r_resp_(0),
      ar_ready_(false),
      aw_latched_(false),
      w_latched_(false),
      aw_addr_latched_(0),
      w_data_latched_(0),
      w_strb_latched_(0),
      b_busy_(false),
      w_latency_(0),
      b_resp_valid_(false),
      b_resp_(0),
      aw_ready_(false),
      w_ready_(false),
      prev_ar_stalled_(false),
      prev_araddr_(0),
      prev_aw_stalled_(false),
      prev_awaddr_(0),
      prev_w_stalled_(false),
      prev_wdata_(0),
      prev_wstrb_(0) {}

void AxiLiteRam::reset_state() {
    r_busy_         = false;
    r_addr_latched_ = 0;
    r_latency_      = 0;
    r_resp_valid_   = false;
    r_data_         = 0;
    r_resp_         = 0;
    ar_ready_       = false;

    aw_latched_      = false;
    w_latched_       = false;
    aw_addr_latched_ = 0;
    w_data_latched_  = 0;
    w_strb_latched_  = 0;
    b_busy_          = false;
    w_latency_       = 0;
    b_resp_valid_    = false;
    b_resp_          = 0;
    aw_ready_        = false;
    w_ready_         = false;

    prev_ar_stalled_ = false;
    prev_araddr_     = 0;
    prev_aw_stalled_ = false;
    prev_awaddr_     = 0;
    prev_w_stalled_  = false;
    prev_wdata_      = 0;
    prev_wstrb_      = 0;
}

int AxiLiteRam::next_delay() {
    if (!stall_mode_) {
        return 0;
    }
    std::uniform_int_distribution<int> dist(0, 5);
    return dist(rng_);
}

bool AxiLiteRam::next_ready() {
    if (!stall_mode_) {
        return true;
    }
    // 40% chance of ready per cycle so handshakes stall regularly
    std::uniform_int_distribution<int> dist(0, 4);
    return dist(rng_) < 2;
}

bool AxiLiteRam::has_protocol_error() const {
    return protocol_error_;
}

void AxiLiteRam::tick(const AxiMasterToSlave& in, AxiSlaveToMaster& out, bool rstn) {
    if (!rstn) {
        reset_state();
        out = AxiSlaveToMaster{};
        return;
    }

    // Check AXI "no take-backs" rule on stalled master channels
    if (prev_ar_stalled_ && (in.arvalid == 0 || in.araddr != prev_araddr_)) {
        std::fprintf(stderr, "[AXI PROTOCOL ERROR] AR changed while stalled!\n");
        protocol_error_ = true;
    }
    if (prev_aw_stalled_ && (in.awvalid == 0 || in.awaddr != prev_awaddr_)) {
        std::fprintf(stderr, "[AXI PROTOCOL ERROR] AW changed while stalled!\n");
        protocol_error_ = true;
    }
    if (prev_w_stalled_ &&
        (in.wvalid == 0 || in.wdata != prev_wdata_ || in.wstrb != prev_wstrb_)) {
        std::fprintf(stderr, "[AXI PROTOCOL ERROR] W changed while stalled!\n");
        protocol_error_ = true;
    }

    // Remember stalled channels for the next cycle's stability check
    prev_ar_stalled_ = (in.arvalid != 0) && !ar_ready_;
    prev_araddr_     = in.araddr;
    prev_aw_stalled_ = (in.awvalid != 0) && !aw_ready_;
    prev_awaddr_     = in.awaddr;
    prev_w_stalled_  = (in.wvalid != 0) && !w_ready_;
    prev_wdata_      = in.wdata;
    prev_wstrb_      = in.wstrb;

    // Detect handshakes occurring on this rising edge
    bool ar_fire = (in.arvalid != 0) && ar_ready_;
    bool r_fire  = r_resp_valid_ && (in.rready != 0);

    bool aw_fire = (in.awvalid != 0) && aw_ready_;
    bool w_fire  = (in.wvalid != 0) && w_ready_;
    bool b_fire  = b_resp_valid_ && (in.bready != 0);

    // -------------------- Read Path --------------------
    if (r_fire) {
        r_resp_valid_ = false;
        r_busy_       = false;
        r_data_       = 0;
        r_resp_       = 0;
    } else if (r_busy_ && !r_resp_valid_) {
        r_latency_--;
        if (r_latency_ <= 0) {
            uint32_t word = 0;
            int rc = ram_.read(r_addr_latched_, word);
            r_data_       = (rc == 1) ? word : 0U;
            r_resp_       = (rc == 1) ? 0U : 2U; // 0 = OKAY, 2 = SLVERR
            r_resp_valid_ = true;
        }
    }

    if (ar_fire) {
        r_addr_latched_ = in.araddr;
        r_busy_         = true;
        ar_ready_       = false;

        int delay = next_delay();
        if (delay == 0) {
            uint32_t word = 0;
            int rc = ram_.read(r_addr_latched_, word);
            r_data_       = (rc == 1) ? word : 0U;
            r_resp_       = (rc == 1) ? 0U : 2U;
            r_resp_valid_ = true;
        } else {
            r_latency_ = delay;
        }
    }

    if (!r_busy_ && !ar_ready_) {
        ar_ready_ = next_ready();
    }

    // -------------------- Write Path -------------------
    if (b_fire) {
        b_resp_valid_ = false;
        b_busy_       = false;
        aw_latched_   = false;
        w_latched_    = false;
        b_resp_       = 0;
    }

    if (aw_fire) {
        aw_latched_      = true;
        aw_addr_latched_ = in.awaddr;
        aw_ready_        = false;
    }
    if (w_fire) {
        w_latched_      = true;
        w_data_latched_ = in.wdata;
        w_strb_latched_ = in.wstrb;
        w_ready_        = false;
    }

    if (!b_busy_ && aw_latched_ && w_latched_) {
        b_busy_ = true;
        int delay = next_delay();
        if (delay == 0) {
            int rc = ram_.write(aw_addr_latched_, w_data_latched_, w_strb_latched_);
            b_resp_       = (rc == 1) ? 0U : 2U;
            b_resp_valid_ = true;
        } else {
            w_latency_ = delay;
        }
    } else if (b_busy_ && !b_resp_valid_) {
        w_latency_--;
        if (w_latency_ <= 0) {
            int rc = ram_.write(aw_addr_latched_, w_data_latched_, w_strb_latched_);
            b_resp_       = (rc == 1) ? 0U : 2U;
            b_resp_valid_ = true;
        }
    }

    if (!b_busy_ && !aw_latched_ && !aw_ready_) {
        aw_ready_ = next_ready();
    }
    if (!b_busy_ && !w_latched_ && !w_ready_) {
        w_ready_ = next_ready();
    }

    // -------------------- Drive Outputs ----------------
    out.arready = ar_ready_ ? 1U : 0U;
    out.rdata   = r_resp_valid_ ? r_data_ : 0U;
    out.rresp   = r_resp_valid_ ? r_resp_ : 0U;
    out.rvalid  = r_resp_valid_ ? 1U : 0U;

    out.awready = aw_ready_ ? 1U : 0U;
    out.wready  = w_ready_ ? 1U : 0U;
    out.bresp   = b_resp_valid_ ? b_resp_ : 0U;
    out.bvalid  = b_resp_valid_ ? 1U : 0U;
}