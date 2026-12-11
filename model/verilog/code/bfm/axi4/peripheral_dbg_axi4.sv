// AXI4 bus functional model with a ready/valid command interface.
// Submit one command at a time. REQ_ADDR is a byte address and REQ_SIZE is log2(bytes).
// Request and response data are right justified. The model selects the bus byte lanes.
// Hold REQ_VALID and its payload until REQ_READY. Hold the response until RESP_READY.
// Response codes: 0 = OK, 1 = invalid command or protocol response, 2 = target error,
// 3 = AXI decode error. The model waits for bus completion or an explicit reset.
// The bus pins can connect to the optional reference target included below.
// AXI4 commands generate one beat. AW and W may handshake independently.

module peripheral_dbg_axi4 #(
    parameter int ID_WIDTH = 4
) (
    input logic aclk,
    input logic aresetn,

    // Host command and response channels.
    input logic req_valid,
    output logic req_ready,
    input logic req_write,
    input logic [31:0] req_addr,
    input logic [1:0] req_size,
    input logic [31:0] req_wdata,
    output logic resp_valid,
    input logic resp_ready,
    output logic [1:0] resp_code,
    output logic [31:0] resp_rdata,
    input logic [ID_WIDTH-1:0] req_id,

    // Bus master interface, matching the UART target pinout.
    output logic [ID_WIDTH-1:0] awid,
    output logic [31:0] awaddr,
    output logic [7:0] awlen,
    output logic [2:0] awsize,
    output logic [1:0] awburst,
    output logic awlock,
    output logic [3:0] awcache,
    output logic [2:0] awprot,
    output logic [3:0] awqos,
    output logic [3:0] awregion,
    output logic awvalid,
    input logic awready,
    output logic [31:0] wdata,
    output logic [3:0] wstrb,
    output logic wlast,
    output logic wvalid,
    input logic wready,
    input logic [ID_WIDTH-1:0] bid,
    input logic [1:0] bresp,
    input logic bvalid,
    output logic bready,
    output logic [ID_WIDTH-1:0] arid,
    output logic [31:0] araddr,
    output logic [7:0] arlen,
    output logic [2:0] arsize,
    output logic [1:0] arburst,
    output logic arlock,
    output logic [3:0] arcache,
    output logic [2:0] arprot,
    output logic [3:0] arqos,
    output logic [3:0] arregion,
    output logic arvalid,
    input logic arready,
    input logic [ID_WIDTH-1:0] rid,
    input logic [31:0] rdata,
    input logic [1:0] rresp,
    input logic rlast,
    input logic rvalid,
    output logic rready
);

    typedef logic [31:0] word_t;
    localparam logic [1:0] OKAY = 2'd0, PROTOCOL = 2'd1, TARGET_ERROR = 2'd2;
    typedef enum int { IDLE, RESPONSE, WRITE_CHANNELS, WRITE_RESPONSE, READ_ADDRESS, READ_RESPONSE,
        DRAIN_READ } state_t;
    state_t state;
    logic [32-1:0] address;
    logic [2-1:0] size_code;
    logic [32-1:0] payload;
    logic [4-1:0] strobe;
    logic [2-1:0] response_code;
    logic [32-1:0] response_data;
    logic [ID_WIDTH-1:0] request_id;
    logic aw_sent;
    logic w_sent;

    // Translate the abstract transfer size and byte address to bus byte enables.
    function automatic logic [3:0] select_lanes(input logic [1:0] size, input word_t addr);
        case (size)
            0: return 4'b0001 << addr[1:0];
            1: return 4'b0011 << addr[1:0];
            2: return 4'b1111;
            default: return 4'b0000;
        endcase
    endfunction

    function automatic word_t data_mask(input logic [1:0] size);
        case (size)
            0: return 32'h000000FF;
            1: return 32'h0000FFFF;
            default: return 32'hFFFFFFFF;
        endcase
    endfunction

    function automatic word_t unpack_data(input word_t data, addr, input logic [1:0] size);
        return (data >> {addr[1:0], 3'b000}) & data_mask(size);
    endfunction

    function automatic logic valid_command(
        input word_t addr, data, input logic [1:0] size, input logic wr
    );
        return size != 2'b11 && (size != 2'b01 || !addr[0]) &&
               (size != 2'b10 || addr[1:0] == 2'b00) &&
               (!wr || (data & ~data_mask(size)) == 0);
    endfunction

    initial begin
        assert (ID_WIDTH >= 1 && ID_WIDTH <= 16)
            else $fatal(1, "ID_WIDTH must be between 1 and 16");
    end

    // Derive bus outputs from the latched command and the current handshake phase.
    always_comb begin
        req_ready = '0;
        resp_valid = '0;
        resp_code = '0;
        resp_rdata = '0;
        awid = '0;
        awaddr = '0;
        awlen = '0;
        awsize = '0;
        awburst = '0;
        awlock = '0;
        awcache = '0;
        awprot = '0;
        awqos = '0;
        awregion = '0;
        awvalid = '0;
        wdata = '0;
        wstrb = '0;
        wlast = '0;
        wvalid = '0;
        bready = '0;
        arid = '0;
        araddr = '0;
        arlen = '0;
        arsize = '0;
        arburst = '0;
        arlock = '0;
        arcache = '0;
        arprot = '0;
        arqos = '0;
        arregion = '0;
        arvalid = '0;
        rready = '0;

        if ((aresetn == 1'd1)) begin
            case (state)
                IDLE: begin
                    req_ready = 1'd1;
                end
                RESPONSE: begin
                    resp_valid = 1'd1;
                    resp_code = response_code;
                    resp_rdata = response_data;
                end
                WRITE_CHANNELS: begin
                    // AW and W may be accepted in either order.
                    awid = request_id;
                    awaddr = address;
                    awsize = {1'b0, size_code};
                    awburst = 2'd1;
                    awvalid = !aw_sent;
                    wdata = payload;
                    wstrb = strobe;
                    wlast = 1'd1;
                    wvalid = !w_sent;
                end
                WRITE_RESPONSE: begin
                    bready = 1'd1;
                end
                READ_ADDRESS: begin
                    arid = request_id;
                    araddr = address;
                    arsize = {1'b0, size_code};
                    arburst = 2'd1;
                    arvalid = 1'd1;
                end
                READ_RESPONSE, DRAIN_READ: begin
                    rready = 1'd1;
                end
            endcase
        end
    end

    // Latch an accepted command once and retain its response until consumed.
    always_ff @(posedge aclk) begin
        if ((aresetn == 1'd0)) begin
            state <= IDLE;
            address <= 32'd0;
            size_code <= 2'd0;
            payload <= 32'd0;
            strobe <= 4'd0;
            response_code <= OKAY;
            response_data <= 32'd0;
            request_id <= ID_WIDTH'(0);
            aw_sent <= 1'd0;
            w_sent <= 1'd0;
        end else begin
            case (state)
                IDLE: begin
                    if ((req_valid == 1'd1)) begin
                        if (valid_command(req_addr, req_wdata, req_size, req_write)) begin
                            address <= req_addr;
                            size_code <= req_size;
                            payload <= req_wdata << {req_addr[1:0], 3'b000};
                            strobe <= select_lanes(req_size, req_addr);
                            request_id <= req_id;
                            aw_sent <= 1'd0;
                            w_sent <= 1'd0;
                            if ((req_write == 1'd1)) begin
                                state <= WRITE_CHANNELS;
                            end else begin
                                state <= READ_ADDRESS;
                            end
                        end else begin
                            response_code <= PROTOCOL;
                            response_data <= '0;
                            state <= RESPONSE;
                        end
                    end
                end
                RESPONSE: begin
                    if ((resp_ready == 1'd1)) begin
                        state <= IDLE;
                    end
                end
                WRITE_CHANNELS: begin
                    if ((awready == 1'd1)) begin
                        aw_sent <= 1'd1;
                    end
                    if ((wready == 1'd1)) begin
                        w_sent <= 1'd1;
                    end
                    if ((((aw_sent == 1'd1) || (awready == 1'd1)) && ((w_sent == 1'd1) || (wready == 1'd1)))) begin
                        state <= WRITE_RESPONSE;
                    end
                end
                WRITE_RESPONSE: begin
                    if ((bvalid == 1'd1)) begin
                        if (((bid != request_id) || (bresp == PROTOCOL))) begin
                            response_code <= PROTOCOL;
                            response_data <= '0;
                            state <= RESPONSE;
                        end else begin
                            response_code <= bresp;
                            response_data <= '0;
                            state <= RESPONSE;
                        end
                    end
                end
                READ_ADDRESS: begin
                    if ((arready == 1'd1)) begin
                        state <= READ_RESPONSE;
                    end
                end
                READ_RESPONSE: begin
                    if ((rvalid == 1'd1)) begin
                        if ((rlast == 1'd0)) begin
                            // Drain an invalid multi-beat response through RLAST before taking a new request.
                            state <= DRAIN_READ;
                        end else begin
                            if (((rid != request_id) || (rresp == PROTOCOL))) begin
                                response_code <= PROTOCOL;
                                response_data <= '0;
                                state <= RESPONSE;
                            end else begin
                                if ((rresp == OKAY)) begin
                                    response_code <= OKAY;
                                    response_data <= unpack_data(rdata, address, size_code);
                                    state <= RESPONSE;
                                end else begin
                                    response_code <= rresp;
                                    response_data <= '0;
                                    state <= RESPONSE;
                                end
                            end
                        end
                    end
                end
                DRAIN_READ: begin
                    if (((rvalid == 1'd1) && (rlast == 1'd1))) begin
                        response_code <= PROTOCOL;
                        response_data <= '0;
                        state <= RESPONSE;
                    end
                end
            endcase
        end
    end
endmodule

// Optional AXI4 reference target for the BFM.
// The default window contains eight 32-bit registers. Reset clears their contents.
// The bus address and byte lanes follow the UART slave interface.

module peripheral_bfm_target_axi4 #(
    parameter int DEPTH_WORDS         = 8,
    parameter int ID_WIDTH           = 4,
    parameter logic [31:0] BASE_ADDR = 32'h00000000
) (
    input logic aclk,
    input logic aresetn,

    // AXI4 write address channel (AW).
    input logic [ID_WIDTH - 1:0] awid,
    input logic [31:0] awaddr,
    input logic [7:0] awlen,
    input logic [2:0] awsize,
    input logic [1:0] awburst,
    input logic awlock,
    input logic [3:0] awcache,
    input logic [2:0] awprot,
    input logic [3:0] awqos,
    input logic [3:0] awregion,
    input logic awvalid,
    output logic awready,

    // AXI4 write data channel (W).
    input logic [31:0] wdata,
    input logic [3:0] wstrb,
    input logic wlast,
    input logic wvalid,
    output logic wready,

    // AXI4 write response channel (B).
    output logic [ID_WIDTH - 1:0] bid,
    output logic [1:0] bresp,
    output logic bvalid,
    input logic bready,

    // AXI4 read address channel (AR).
    input logic [ID_WIDTH - 1:0] arid,
    input logic [31:0] araddr,
    input logic [7:0] arlen,
    input logic [2:0] arsize,
    input logic [1:0] arburst,
    input logic arlock,
    input logic [3:0] arcache,
    input logic [2:0] arprot,
    input logic [3:0] arqos,
    input logic [3:0] arregion,
    input logic arvalid,
    output logic arready,

    // AXI4 read data channel (R).
    output logic [ID_WIDTH - 1:0] rid,
    output logic [31:0] rdata,
    output logic [1:0] rresp,
    output logic rlast,
    output logic rvalid,
    input logic rready
);
    typedef logic [31:0] word_t;
    typedef word_t ram_t [0:DEPTH_WORDS-1];
    localparam int WINDOW_SIZE = DEPTH_WORDS * 4;

    localparam int RESP_OKAY   = 0;
    localparam int RESP_SLVERR = 2;
    localparam int RESP_DECERR = 3;

    typedef struct packed {
        // One staged write. A bus adapter commits it only when the transfer completes.
        int write_index;
        int write_mask;
        word_t write_data;

        // Transaction state for the bus interface.
        // AXI4 write burst address, beat counters, ID, and accumulated response.
        logic signed [31:0] aw_active;
        word_t aw_address;
        logic signed [31:0] aw_count;
        logic signed [31:0] aw_left;
        logic signed [31:0] aw_size;
        logic signed [31:0] aw_burst;
        logic signed [31:0] aw_ident;
        logic signed [31:0] aw_error;
        logic signed [31:0] aw_bad;

        // Buffered AXI4 write-data beat and byte strobes.
        logic signed [31:0] w_pending;
        word_t w_value;
        logic signed [31:0] w_mask;
        logic signed [31:0] w_last;

        // Buffered AXI4 write response.
        logic signed [31:0] b_pending;
        logic signed [31:0] b_ident;
        logic signed [31:0] b_error;

        // AXI4 read burst address, beat counters, and ID.
        logic signed [31:0] ar_active;
        word_t ar_address;
        logic signed [31:0] ar_count;
        logic signed [31:0] ar_left;
        logic signed [31:0] ar_size;
        logic signed [31:0] ar_burst;
        logic signed [31:0] ar_ident;
        logic signed [31:0] ar_bad;

        // Buffered AXI4 read response beat.
        logic signed [31:0] r_pending;
        word_t r_value;
        logic signed [31:0] r_ident;
        logic signed [31:0] r_error;
        logic signed [31:0] r_last;
    } state_t;

    typedef struct packed {
        word_t data;
        int err;
    } result_t;

    // The reference register bank is cleared by the bus clock during reset.
    ram_t ram;

    // Bus protocol encodings.
    localparam int AXI_FIXED = 0;
    localparam int AXI_INCR  = 1;
    localparam int AXI_WRAP  = 2;

    function automatic word_t word(input int n);
        return word_t'(n);
    endfunction

    function automatic word_t shl(input word_t v, input int n);
        return v << n;
    endfunction

    function automatic int pow2(input int n);
        return 32'd1 << n;
    endfunction

    function automatic int field(input word_t v, input int lo, input int width);
        return int'((v >> lo) & ((32'h1 << width) - 1));
    endfunction

    function automatic int bitval(input int n, input int k);
        return (n >> k) & 1;
    endfunction

    function automatic bit has(input int n, input int k);
        return bitval(n, k) == 1;
    endfunction

    function automatic word_t byte_mask(input int m);
        word_t v;
        v = word(0);
        for (int k = 0; k < 4; k++) begin
            if (has(m, k)) begin
                v = (v | shl(word(255), (8 * k)));
            end
        end
        return v;
    endfunction

    function automatic int iand(input int a, b);
        return a & b;
    endfunction

    function automatic int lanes(input word_t addr, input int size);
        int lo;
        int n;
        if (((size < 0) || (size > 2))) begin
            return 0;
        end
        lo = field(addr, 0, 2);
        n = pow2(size);
        if ((iand(lo, (n - 1)) != 0)) begin
            return 0;
        end
        return ((pow2(n) - 1) * pow2(lo));
    endfunction

    function automatic bit burst_ok(
        input word_t addr,
        input int count,
        input int size,
        input int burst,
        input int lock_bit
    );
        int step;
        int low;
        if (((lanes(addr, size) == 0) || (lock_bit != 0) || (burst > 2))) begin
            return 1'b0;
        end
        step = pow2(size);
        low = field(addr, 0, 12);
        if ((burst == AXI_FIXED)) begin
            return ((count <= 16) && ((low + step) <= 4096));
        end
        if ((burst == AXI_INCR)) begin
            return ((low + (count * step)) <= 4096);
        end
        return ((count == 2) || (count == 4) || (count == 8) || (count == 16));
    endfunction

    function automatic word_t burst_next(input word_t addr, input int count, input int size, input int burst);
        int step;
        int span;
        if (((burst == AXI_FIXED) || (size > 2))) begin
            return addr;
        end
        step = pow2(size);
        span = (count * step);
        if (((burst == AXI_WRAP) && (span > 0))) begin
            if ((iand(field(addr, 0, 12), (span - 1)) == (span - step))) begin
                return (addr - word((span - step)));
            end
        end
        return (addr + word(step));
    endfunction

    // Decode byte addresses inside the exact memory window, even for a non-power-of-two depth.
    // The base-address check prevents address-space wrap in the decoded window.
    function automatic int decode(input word_t addr);
        word_t delta;
        delta = addr - BASE_ADDR;
        if (delta >= word(WINDOW_SIZE))
            return -1;
        return int'(delta >> 2);
    endfunction

    // Service one read or stage one byte-enabled write to the single memory port.
    // The bus adapter separately checks protocol-specific alignment and strobes.
    task automatic access_ram(
        inout state_t s,
        const ref ram_t contents,
        input word_t addr,
        input int wr,
        input word_t data,
        input int mask,
        output result_t result
    );
        int index;
        result = '{data: '0, err: RESP_OKAY};
        index = decode(addr);
        if (index < 0)
            result.err = RESP_DECERR;
        else if (wr == 0)
            result.data = contents[index] & byte_mask(mask);
        else begin
            s.write_index = index;
            s.write_mask  = mask;
            s.write_data  = data;
        end
    endtask

    function automatic state_t reset_state();
        return '0;
    endfunction

    state_t q, next_state;

    // Validate the complete RAM window.
    initial begin
        assert (BASE_ADDR[1:0] == 2'b00)
            else $fatal(1, "BASE_ADDR must be word aligned");
        assert (33'(BASE_ADDR) + 33'(WINDOW_SIZE) <= 33'h100000000)
            else $fatal(1, "RAM window exceeds the address space");
        assert (ID_WIDTH >= 1 && ID_WIDTH <= 16)
            else $fatal(1, "ID_WIDTH must be between 1 and 16");
    end

    // Commit only the selected lanes at the clock edge. Read data is captured
    // by the bus adapter where the protocol requires a buffered response.
    always_ff @(posedge aclk) begin : memory_write
        if (aresetn == 1'b0) begin
            for (int index = 0; index < DEPTH_WORDS; index++)
                ram[index] <= '0;
        end else begin
            for (int lane = 0; lane < 4; lane++) begin
                if (has(next_state.write_mask, lane))
                    ram[next_state.write_index][8 * lane +: 8] <= next_state.write_data[8 * lane +: 8];
            end
        end
    end

    // Drive bus outputs and compute the next state from the current clock cycle.
    always_comb begin : next_logic
        state_t s;
        result_t res;
        int expected;
        int mask;
        int p_aresetn;
        int p_awid;
        word_t p_awaddr;
        int p_awlen;
        int p_awsize;
        int p_awburst;
        int p_awlock;
        int p_awcache;
        int p_awprot;
        int p_awqos;
        int p_awregion;
        int p_awvalid;
        int p_awready;
        word_t p_wdata;
        int p_wstrb;
        int p_wlast;
        int p_wvalid;
        int p_wready;
        int p_bid;
        int p_bresp;
        int p_bvalid;
        int p_bready;
        int p_arid;
        word_t p_araddr;
        int p_arlen;
        int p_arsize;
        int p_arburst;
        int p_arlock;
        int p_arcache;
        int p_arprot;
        int p_arqos;
        int p_arregion;
        int p_arvalid;
        int p_arready;
        int p_rid;
        word_t p_rdata;
        int p_rresp;
        int p_rlast;
        int p_rvalid;
        int p_rready;

        p_aresetn = int'(aresetn);
        p_awid = int'(awid);
        p_awaddr = awaddr;
        p_awlen = int'(awlen);
        p_awsize = int'(awsize);
        p_awburst = int'(awburst);
        p_awlock = int'(awlock);
        p_awcache = int'(awcache);
        p_awprot = int'(awprot);
        p_awqos = int'(awqos);
        p_awregion = int'(awregion);
        p_awvalid = int'(awvalid);
        p_awready = 0;
        p_wdata = wdata;
        p_wstrb = int'(wstrb);
        p_wlast = int'(wlast);
        p_wvalid = int'(wvalid);
        p_wready = 0;
        p_bid = 0;
        p_bresp = 0;
        p_bvalid = 0;
        p_bready = int'(bready);
        p_arid = int'(arid);
        p_araddr = araddr;
        p_arlen = int'(arlen);
        p_arsize = int'(arsize);
        p_arburst = int'(arburst);
        p_arlock = int'(arlock);
        p_arcache = int'(arcache);
        p_arprot = int'(arprot);
        p_arqos = int'(arqos);
        p_arregion = int'(arregion);
        p_arvalid = int'(arvalid);
        p_arready = 0;
        p_rid = 0;
        p_rdata = word(0);
        p_rresp = 0;
        p_rlast = 0;
        p_rvalid = 0;
        p_rready = int'(rready);
        s = q;
        s.write_mask = 0;
        res.data = word(0);
        res.err = RESP_OKAY;
        if ((p_aresetn == 0)) begin
            s = reset_state();
        end else begin

            // Independent address and data buffers feed a register port that gives writes priority.
            // The model accepts cache, protection, QoS, and region attributes as sideband inputs.
            if (((s.aw_active == 0) && (s.b_pending == 0))) begin
                p_awready = 1;
            end
            if (((s.w_pending == 0) && (s.b_pending == 0))) begin
                p_wready = 1;
            end
            if (((s.ar_active == 0) && (s.r_pending == 0))) begin
                p_arready = 1;
            end

            // Hold B and R responses until their respective handshakes.
            p_bvalid = s.b_pending;
            p_bid = s.b_ident;
            p_bresp = s.b_error;
            p_rvalid = s.r_pending;
            p_rid = s.r_ident;
            p_rdata = s.r_value;
            p_rresp = s.r_error;
            p_rlast = s.r_last;
            if (((p_bvalid == 1) && (p_bready == 1))) begin
                s.b_pending = 0;
            end
            if (((p_rvalid == 1) && (p_rready == 1))) begin
                s.r_pending = 0;
            end

            // Capture independent AW, W, and AR handshakes.
            if (((p_awready == 1) && (p_awvalid == 1))) begin
                s.aw_active = 1;
                s.aw_address = p_awaddr;
                s.aw_count = (p_awlen + 1);
                s.aw_left = s.aw_count;
                s.aw_size = p_awsize;
                s.aw_burst = p_awburst;
                s.aw_ident = p_awid;
                s.aw_error = RESP_OKAY;
                s.aw_bad = 0;
                if ((!burst_ok(p_awaddr, s.aw_count, p_awsize, p_awburst, p_awlock))) begin
                    s.aw_bad = 1;
                    s.aw_error = RESP_SLVERR;
                end
            end
            if (((p_wready == 1) && (p_wvalid == 1))) begin
                s.w_pending = 1;
                s.w_value = p_wdata;
                s.w_mask = p_wstrb;
                s.w_last = p_wlast;
            end
            if (((p_arready == 1) && (p_arvalid == 1))) begin
                s.ar_active = 1;
                s.ar_address = p_araddr;
                s.ar_count = (p_arlen + 1);
                s.ar_left = s.ar_count;
                s.ar_size = p_arsize;
                s.ar_burst = p_arburst;
                s.ar_ident = p_arid;
                s.ar_bad = 0;
                if ((!burst_ok(p_araddr, s.ar_count, p_arsize, p_arburst, p_arlock))) begin
                    s.ar_bad = 1;
                end
            end

            // Service one write beat, checking WLAST and byte strobes before register access.
            if (((s.aw_active == 1) && (s.w_pending == 1))) begin
                expected = 0;
                if ((s.aw_left == 1)) begin
                    expected = 1;
                end
                mask = lanes(s.aw_address, s.aw_size);
                if (((s.w_last != expected) || (iand(s.w_mask, (15 - mask)) != 0))) begin
                    if ((s.aw_error < RESP_SLVERR)) begin
                        s.aw_error = RESP_SLVERR;
                    end
                end else begin
                    if ((s.aw_bad == 0)) begin
                        access_ram(s, ram, s.aw_address, 1, s.w_value, s.w_mask, res);
                        if ((res.err > s.aw_error)) begin
                            s.aw_error = res.err;
                        end
                    end
                end
                s.w_pending = 0;
                s.aw_left = (s.aw_left - 1);
                if (((expected == 1) || (s.w_last == 1))) begin
                    s.b_pending = 1;
                    s.b_ident = s.aw_ident;
                    s.b_error = s.aw_error;
                    s.aw_active = 0;
                end else begin
                    s.aw_address = burst_next(s.aw_address, s.aw_count, s.aw_size, s.aw_burst);
                end
            end else begin
                // Fill a free R response slot when the register port is available.
                if (((s.ar_active == 1) && (s.r_pending == 0))) begin
                    s.r_value = word(0);
                    s.r_error = RESP_SLVERR;
                    if ((s.ar_bad == 0)) begin
                        access_ram(s, ram, s.ar_address, 0, word(0), lanes(s.ar_address, s.ar_size), res);
                        s.r_value = res.data;
                        s.r_error = res.err;
                    end
                    s.r_ident = s.ar_ident;
                    s.r_pending = 1;
                    s.r_last = 0;
                    s.ar_left = (s.ar_left - 1);
                    if ((s.ar_left == 0)) begin
                        s.r_last = 1;
                        s.ar_active = 0;
                    end else begin
                        s.ar_address = burst_next(s.ar_address, s.ar_count, s.ar_size, s.ar_burst);
                    end
                end
            end
        end

        // Publish the updated state and interface outputs.
        next_state = s;
        awready = (p_awready != 0);
        wready = (p_wready != 0);
        bid = p_bid[ID_WIDTH - 1:0];
        bresp = p_bresp[2 - 1:0];
        bvalid = (p_bvalid != 0);
        arready = (p_arready != 0);
        rid = p_rid[ID_WIDTH - 1:0];
        rdata = p_rdata;
        rresp = p_rresp[2 - 1:0];
        rlast = (p_rlast != 0);
        rvalid = (p_rvalid != 0);
    end

    // Commit the next state on the clock edge and apply the interface reset.
    always_ff @(posedge aclk or negedge aresetn) begin
        if (aresetn == 1'b0)
            q <= reset_state();
        else
            q <= next_state;
    end
endmodule
