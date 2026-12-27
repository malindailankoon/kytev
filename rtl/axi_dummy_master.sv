module axi_dummy_master#(

)(
    input logic clk, rstn, 

    // read address channel
    output logic [31:0] araddr,
    output logic arvalid,
    input logic arready,

    // read data channel
    input logic [31:0] rdata,
    input logic [1:0] rresp,
    input logic rvalid,
    output logic rready,

    // write address channel
    output logic [31:0] awaddr,
    output logic awvalid,
    input logic awready,

    // write data channel
    output logic [31:0] wdata,
    output logic wvalid,
    output logic [3:0] wstrb,
    input logic wready,

    // write response channel
    input logic [1:0] bresp,
    input logic bvalid,
    output logic bready,

    // cpu interface
    input logic req_valid, req_we,
    input logic [31:0] req_addr,
    input logic [31:0] req_wdata,
    input logic [3:0] wstrb,
    output logic req_ready,
    output logic [31:0] resp_rdata,
    output logic resp_valid,
    output logic resp_err,

);

    typedef enum logic[2:0] { 
        IDLE,
        AXI_RREQ,
        AXI_WREQ,
        AXI_RWAIT,
        AXI_WWAIT
    } state_t;


    state_t current_state, next_state;

    logic [31:0] data_reg, addr_reg;
    logic addr_reg_latched, data_reg_latched, strb_reg_latched;
    logic [3:0] strb_reg;
    logic do_reset;


    always_ff @( posedge clk ) begin : state_transition
        current_state <= next_state;
    end


    always_comb begin
        next_state = current_state;

        case (current_state)
            IDLE: begin
                if (!rstn) next_state = IDLE;
                else if (req_valid) begin
                    if (we) next_state = AXI_WREQ;
                    else next_state = AXI_RREQ;
                end
            end

            AXI_RREQ: begin
                if (arready) next_state = AXI_RWAIT;
            end

            AXI_RWAIT: begin
                if (rvalid) begin
                    if (do_reset) next_state = IDLE;
                    else if (req_valid) begin
                        if (we) next_state = AXI_WREQ;
                        else next_state = AXI_RREQ;
                    end else next_state = IDLE;
                end
            end

            AXI_WREQ: begin
                if (awready) next_state = AXI_WWAIT;
            end

            AXI_WWAIT: begin
                if (bvalid) begin
                    if (do_reset) next_state = IDLE;
                    else if (req_valid) begin
                        if (we) next_state = AXI_WREQ;
                        else next_state = AXI_RREQ;
                    end else next_state = IDLE;
                end
            end
        endcase
    end



    always_ff @(posedge clk) begin
        if (!rstn) do_reset <= 1'b1;
        else begin

            req_ready <= '0;
            rdata <= '0; // is it necessary to have default value for rdata?
            resp_valid <= '0;
            resp_err <= '0;

            araddr <= '0;
            arvalid <= '0;

            rready <= '0;

            awaddr <= '0;
            awvalid <= '0;

            wdata <= '0;
            wvalid <= '0;
            wstrb <= '0;

            bready <= '0;

            addr_reg <= addr_reg;
            data_reg <= data_reg;
            strb_reg <= strb_reg;
            addr_reg_latched <= addr_reg_latched;
            data_reg_latched <= data_reg_latched;
            strb_reg_latched <= strb_reg_latched;

            case (next_state)
                IDLE: begin
                    do_reset <= 1'b0;
                    data_reg <= '0;
                    addr_reg <= '0;
                    strb_reg <= '0;
                    addr_reg_latched <= 1'b0;
                    data_reg_latched <= 1'b0;
                    strb_reg_latched <= 1'b0;
                    req_ready <= 1'b1;
                end

                AXI_RREQ: begin
                    if (addr_reg_latched) begin
                        araddr <= addr_reg;
                    end else begin
                        araddr <= req_addr;
                        addr_reg_latched <= 1'b1;
                        addr_reg <= req_addr;
                    end
                    arvalid <= 1'b1;
                    rready <= 1'b1;
                end

                AXI_RWAIT: begin

                end

                AXI_WREQ: begin

                end

                AXI_WWAIT: begin

                end
            endcase
        end


    end


    

endmodule
