// AHB4 bus functional model with a ready/valid command interface.
// Submit one command at a time. REQ_ADDR is a byte address and REQ_SIZE is log2(bytes).
// Request and response data are right justified. The model selects the bus byte lanes.
// Hold REQ_VALID and its payload until REQ_READY. Hold the response until RESP_READY.
// Response codes: 0 = OK, 1 = invalid command or protocol response, 2 = target error,
// 3 = AXI decode error. The model waits for bus completion or an explicit reset.
// The bus pins can connect to the optional reference target included below.
// Each command runs on the supplied protocol clock.

module peripheral_dbg_ahb4 (
    input logic hclk,
    input logic hresetn,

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

    // Bus master interface, matching the UART target pinout.
    output logic hsel,
    output logic [31:0] haddr,
    output logic [1:0] htrans,
    output logic hwrite,
    output logic [2:0] hsize,
    output logic [2:0] hburst,
    output logic [3:0] hprot,
    output logic hmastlock,
    output logic [31:0] hwdata,
    output logic hready,
    input logic [31:0] hrdata,
    input logic hreadyout,
    input logic hresp
);

    typedef logic [31:0] word_t;
    localparam logic [1:0] OKAY = 2'd0, PROTOCOL = 2'd1, TARGET_ERROR = 2'd2;
    typedef enum int { IDLE, RESPONSE, ADDRESS_PHASE, DATA_PHASE } state_t;
    state_t state;
    logic [32-1:0] address;
    logic [2-1:0] size_code;
    logic [32-1:0] payload;
    logic [2-1:0] response_code;
    logic [32-1:0] response_data;
    logic write_request;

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

    // In a point-to-point connection, HREADY follows the selected target.
    assign hready = hresetn && hreadyout;

    // Derive bus outputs from the latched command and the current handshake phase.
    always_comb begin
        req_ready = '0;
        resp_valid = '0;
        resp_code = '0;
        resp_rdata = '0;
        hsel = '0;
        haddr = '0;
        htrans = '0;
        hwrite = '0;
        hsize = '0;
        hburst = '0;
        hprot = '0;
        hmastlock = '0;
        hwdata = '0;

        if ((hresetn == 1'd1)) begin
            case (state)
                IDLE: begin
                    req_ready = 1'd1;
                end
                RESPONSE: begin
                    resp_valid = 1'd1;
                    resp_code = response_code;
                    resp_rdata = response_data;
                end
                ADDRESS_PHASE: begin
                    // Keep NONSEQ and its address controls stable until HREADY.
                    hsel = 1'd1;
                    htrans = 2'd2;
                    haddr = address;
                    hwrite = write_request;
                    hsize = {1'b0, size_code};
                end
                DATA_PHASE: begin
                    hwdata = payload;
                end
            endcase
        end
    end

    // Latch an accepted command once and retain its response until consumed.
    always_ff @(posedge hclk) begin
        if ((hresetn == 1'd0)) begin
            state <= IDLE;
            address <= 32'd0;
            size_code <= 2'd0;
            payload <= 32'd0;
            response_code <= OKAY;
            response_data <= 32'd0;
            write_request <= 1'd0;
        end else begin
            case (state)
                IDLE: begin
                    if ((req_valid == 1'd1)) begin
                        if (valid_command(req_addr, req_wdata, req_size, req_write)) begin
                            address <= req_addr;
                            size_code <= req_size;
                            payload <= req_wdata << {req_addr[1:0], 3'b000};
                            write_request <= req_write;
                            state <= ADDRESS_PHASE;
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
                ADDRESS_PHASE: begin
                    if ((hreadyout == 1'd1)) begin
                        state <= DATA_PHASE;
                    end
                end
                DATA_PHASE: begin
                    // Sample ERROR only on the completing cycle of the AHB response.
                    if ((hreadyout == 1'd1)) begin
                        if ((hresp == 1'd1)) begin
                            response_code <= TARGET_ERROR;
                            response_data <= '0;
                            state <= RESPONSE;
                        end else begin
                            if ((write_request == 1'd1)) begin
                                response_code <= OKAY;
                                response_data <= '0;
                                state <= RESPONSE;
                            end else begin
                                response_code <= OKAY;
                                response_data <= unpack_data(hrdata, address, size_code);
                                state <= RESPONSE;
                            end
                        end
                    end
                end
            endcase
        end
    end
endmodule

// Optional AHB4 reference target for the BFM.
// The default window contains eight 32-bit registers. Reset clears their contents.
// The bus address and byte lanes follow the UART slave interface.

module peripheral_bfm_target_ahb4 #(
    parameter int DEPTH_WORDS         = 8,
    parameter logic [31:0] BASE_ADDR = 32'h00000000
) (
    input logic hclk,
    input logic hresetn,

    // AHB4 address and control phase.
    input logic hsel,
    input logic [31:0] haddr,
    input logic [1:0] htrans,
    input logic hwrite,
    input logic [2:0] hsize,
    input logic [2:0] hburst,
    input logic [3:0] hprot,
    input logic hmastlock,

    // AHB4 data phase and response.
    input logic [31:0] hwdata,
    input logic hready,
    output logic [31:0] hrdata,
    output logic hreadyout,
    output logic hresp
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
        // Saved AHB4 address phase and error response state.
        logic signed [31:0] pending;
        word_t address;
        logic signed [31:0] wr;
        logic signed [31:0] size;
        logic signed [31:0] error_phase;
    } state_t;

    typedef struct packed {
        word_t data;
        int err;
    } result_t;

    // The reference register bank is cleared by the bus clock during reset.
    ram_t ram;

    // Bus protocol encodings.
    localparam int HTRANS_NONSEQ = 2;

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
    end

    // Commit only the selected lanes at the clock edge. Read data is captured
    // by the bus adapter where the protocol requires a buffered response.
    always_ff @(posedge hclk) begin : memory_write
        if (hresetn == 1'b0) begin
            for (int index = 0; index < DEPTH_WORDS; index++)
                ram[index] <= '0;
        end else begin
            for (int lane = 0; lane < 4; lane++) begin
                if (has(next_state.write_mask, lane))
                    ram[next_state.write_index][8 * lane +: 8] <= next_state.write_data[8 * lane +: 8];
            end
        end
    end

    state_t data_trial;
    logic data_error;

    // Generate the local response without reading the global HREADY feedback.
    always_comb begin : data_response
        state_t trial;
        result_t result;
        int mask;

        trial = q;
        trial.write_mask = 0;
        result = '{data: '0, err: RESP_OKAY};
        mask = 0;
        hrdata = '0;
        hresp = 1'b0;
        hreadyout = hresetn;
        data_error = 1'b0;

        if (hresetn && q.pending != 0) begin
            if (q.error_phase != 0) begin
                hresp = 1'b1;
            end else begin
                mask = lanes(q.address, q.size);
                if (mask == 0)
                    result.err = RESP_SLVERR;
                else
                    access_ram(trial, ram, q.address, q.wr, hwdata, mask, result);
                data_error = result.err != RESP_OKAY;
                if (data_error) begin
                    hresp = 1'b1;
                    hreadyout = 1'b0;
                end else begin
                    hrdata = result.data;
                end
            end
        end
        data_trial = trial;
    end

    // Stage the write only when HREADY completes the data phase.
    always_comb begin : next_logic
        state_t s;
        s = q;
        s.write_mask = 0;
        if (!hresetn) begin
            s = reset_state();
        end else begin
            if (q.pending != 0) begin
                if (q.error_phase != 0) begin
                    if (hready) begin
                        s.pending = 0;
                        s.error_phase = 0;
                    end
                end else if (data_error) begin
                    s.error_phase = 1;
                end else if (hready) begin
                    s = data_trial;
                    s.pending = 0;
                end
            end

            // A successful data phase may also accept the next address.
            if (hready && hreadyout && hsel && htrans[1]) begin
                s.pending = 1;
                s.address = haddr;
                s.wr = int'(hwrite);
                s.size = int'(hsize);
                s.error_phase = 0;
            end
        end
        next_state = s;
    end

    // Commit the next state on the clock edge and apply the interface reset.
    always_ff @(posedge hclk or negedge hresetn) begin
        if (hresetn == 1'b0)
            q <= reset_state();
        else
            q <= next_state;
    end
endmodule
