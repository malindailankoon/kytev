module axi_lite_master (
    input  logic        clk,
    input  logic        rstn,

    // Read address channel (AR)
    output logic [31:0] araddr,
    output logic        arvalid,
    input  logic        arready,

    // Read data channel (R)
    input  logic [31:0] rdata,
    input  logic [1:0]  rresp,
    input  logic        rvalid,
    output logic        rready,

    // Write address channel (AW)
    output logic [31:0] awaddr,
    output logic        awvalid,
    input  logic        awready,

    // Write data channel (W)
    output logic [31:0] wdata,
    output logic [3:0]  wstrb,
    output logic        wvalid,
    input  logic        wready,

    // Write response channel (B)
    input  logic [1:0]  bresp,
    input  logic        bvalid,
    output logic        bready,

    // CPU-side simple interface
    input  logic        req_valid,
    input  logic        req_we,
    input  logic [31:0] req_addr,
    input  logic [31:0] req_wdata,
    input  logic [3:0]  req_wstrb,
    output logic        req_ready,
    output logic [31:0] resp_rdata,
    output logic        resp_valid,
    output logic        resp_err
);

    typedef enum logic [2:0] {
        IDLE,
        AXI_RREQ,
        AXI_RWAIT,
        AXI_WREQ,
        AXI_WWAIT
    } state_t;

    state_t current_state;

    // Ready whenever not in reset and waiting in IDLE
    assign req_ready = rstn && (current_state == IDLE);

    always_ff @(posedge clk) begin
        if (!rstn) begin
            current_state <= IDLE;

            araddr     <= 32'b0;
            arvalid    <= 1'b0;
            rready     <= 1'b0;

            awaddr     <= 32'b0;
            awvalid    <= 1'b0;
            wdata      <= 32'b0;
            wstrb      <= 4'b0;
            wvalid     <= 1'b0;
            bready     <= 1'b0;

            resp_rdata <= 32'b0;
            resp_valid <= 1'b0;
            resp_err   <= 1'b0;
        end else begin
            // Default: resp_valid only pulses high for 1 clock cycle
            resp_valid <= 1'b0;

            case (current_state)
                IDLE: begin
                    if (req_valid) begin
                        if (req_we) begin
                            awaddr        <= req_addr;
                            awvalid       <= 1'b1;
                            wdata         <= req_wdata;
                            wstrb         <= req_wstrb;
                            wvalid        <= 1'b1;
                            current_state <= AXI_WREQ;
                        end else begin
                            araddr        <= req_addr;
                            arvalid       <= 1'b1;
                            current_state <= AXI_RREQ;
                        end
                    end
                end

                AXI_RREQ: begin
                    if (arready) begin
                        arvalid       <= 1'b0;
                        rready        <= 1'b1;
                        current_state <= AXI_RWAIT;
                    end
                end

                AXI_RWAIT: begin
                    if (rvalid) begin
                        rready        <= 1'b0;
                        resp_rdata    <= rdata;
                        resp_err      <= (rresp != 2'b00);
                        resp_valid    <= 1'b1;
                        current_state <= IDLE;
                    end
                end

                AXI_WREQ: begin
                    // AW and W are independent; drop each valid as soon as its ready arrives
                    if (awvalid && awready) begin
                        awvalid <= 1'b0;
                    end
                    if (wvalid && wready) begin
                        wvalid <= 1'b0;
                    end
                    // Move on once both channels are either already accepted (valid == 0) or accepted now
                    if ((!awvalid || awready) && (!wvalid || wready)) begin
                        bready        <= 1'b1;
                        current_state <= AXI_WWAIT;
                    end
                end

                AXI_WWAIT: begin
                    if (bvalid) begin
                        bready        <= 1'b0;
                        resp_err      <= (bresp != 2'b00);
                        resp_valid    <= 1'b1;
                        current_state <= IDLE;
                    end
                end

                default: begin
                    current_state <= IDLE;
                end
            endcase
        end
    end

endmodule

