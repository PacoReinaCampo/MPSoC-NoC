// BackBone bus functional model with a ready/valid command interface.
// Submit one command at a time. REQ_ADDR is a byte address and REQ_SIZE is log2(bytes).
// Request and response data are right justified. The model selects the bus byte lanes.
// Hold REQ_VALID and its payload until REQ_READY. Hold the response until RESP_READY.
// Response codes: 0 = OK, 1 = invalid command or protocol response, 2 = target error,
// 3 = AXI decode error. The model waits for bus completion or an explicit reset.
// BackBone uses native 16-bit accesses and has no target error signal.
// Each command runs on the supplied protocol clock.

module peripheral_dbg_bb (
    input logic mclk,
    input logic puc_rst,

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
    output logic [13:0] per_addr,
    output logic per_en,
    output logic [1:0] per_we,
    output logic [15:0] per_din,
    input logic [15:0] per_dout
);

    typedef logic [31:0] word_t;
    localparam logic [1:0] OKAY = 2'd0, PROTOCOL = 2'd1, TARGET_ERROR = 2'd2;
    typedef enum int { IDLE, RESPONSE, LOW_HALF, HIGH_HALF } state_t;
    state_t state;
    logic [32-1:0] address;
    logic [2-1:0] size_code;
    logic [32-1:0] payload;
    logic [4-1:0] strobe;
    logic [2-1:0] response_code;
    logic [32-1:0] response_data;
    logic write_request;
    logic [16-1:0] low_data;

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

    // Derive bus outputs from the latched command and the current handshake phase.
    always_comb begin
        req_ready = '0;
        resp_valid = '0;
        resp_code = '0;
        resp_rdata = '0;
        per_addr = '0;
        per_en = '0;
        per_we = '0;
        per_din = '0;

        if ((puc_rst == 1'd0)) begin
            case (state)
                IDLE: begin
                    req_ready = 1'd1;
                end
                RESPONSE: begin
                    resp_valid = 1'd1;
                    resp_code = response_code;
                    resp_rdata = response_data;
                end
                LOW_HALF, HIGH_HALF: begin
                    per_en = 1'd1;
                    if ((state == LOW_HALF)) begin
                        per_addr = {address[14:2], 1'b0};
                        per_din = payload[15:0];
                        if ((write_request == 1'd1)) begin
                            per_we = strobe[1:0];
                        end
                    end else begin
                        per_addr = {address[14:2], 1'b1};
                        per_din = payload[31:16];
                        if ((write_request == 1'd1)) begin
                            per_we = strobe[3:2];
                        end
                    end
                end
            endcase
        end
    end

    // Latch an accepted command once and retain its response until consumed.
    always_ff @(posedge mclk) begin
        if ((puc_rst == 1'd1)) begin
            state <= IDLE;
            address <= 32'd0;
            size_code <= 2'd0;
            payload <= 32'd0;
            strobe <= 4'd0;
            response_code <= OKAY;
            response_data <= 32'd0;
            write_request <= 1'd0;
            low_data <= 16'd0;
        end else begin
            case (state)
                IDLE: begin
                    if ((req_valid == 1'd1)) begin
                        if ((valid_command(req_addr, req_wdata, req_size, req_write)
                            && (req_addr[31:15] == 17'd0))) begin
                            address <= req_addr;
                            size_code <= req_size;
                            payload <= req_wdata << {req_addr[1:0], 3'b000};
                            strobe <= select_lanes(req_size, req_addr);
                            write_request <= req_write;
                            low_data <= 16'd0;
                            if ((req_addr[1] == 1'd1)) begin
                                state <= HIGH_HALF;
                            end else begin
                                state <= LOW_HALF;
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
                LOW_HALF: begin
                    // Split a 32-bit command into consecutive native halfword cycles.
                    if ((strobe[3:2] != 2'd0)) begin
                        low_data <= per_dout;
                        state <= HIGH_HALF;
                    end else begin
                        if ((write_request == 1'd1)) begin
                            response_code <= OKAY;
                            response_data <= '0;
                            state <= RESPONSE;
                        end else begin
                            response_code <= OKAY;
                            response_data <= unpack_data({16'b0, per_dout}, address, size_code);
                            state <= RESPONSE;
                        end
                    end
                end
                HIGH_HALF: begin
                    if ((write_request == 1'd1)) begin
                        response_code <= OKAY;
                        response_data <= '0;
                        state <= RESPONSE;
                    end else begin
                        response_code <= OKAY;
                        response_data <= unpack_data({per_dout, low_data}, address, size_code);
                        state <= RESPONSE;
                    end
                end
            endcase
        end
    end
endmodule

// Optional BackBone reference target for the BFM.
// The default window contains eight 32-bit registers. Reset clears their contents.
// The bus address and byte lanes follow the UART slave interface.

module peripheral_bfm_target_bb #(
    parameter int DEPTH_WORDS         = 8,
    parameter logic [31:0] BASE_ADDR = 32'h00000180
) (
    input logic mclk,
    input logic puc_rst,

    // BackBone bus interface.
    input logic [13:0] per_addr,
    input logic per_en,
    input logic [1:0] per_we,
    input logic [15:0] per_din,
    output logic [15:0] per_dout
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

    } state_t;

    typedef struct packed {
        word_t data;
        int err;
    } result_t;

    // The reference register bank is cleared by the bus clock during reset.
    ram_t ram;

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
        assert (33'(BASE_ADDR) + 33'(WINDOW_SIZE) <= 33'd32768)
            else $fatal(1, "RAM window exceeds the BackBone address space");
    end

    // Commit only the selected lanes at the clock edge. Read data is captured
    // by the bus adapter where the protocol requires a buffered response.
    always_ff @(posedge mclk) begin : memory_write
        if (puc_rst == 1'b1) begin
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
        word_t addr;
        int high;
        int p_puc_rst;
        int p_per_addr;
        int p_per_en;
        int p_per_we;
        int p_per_din;
        int p_per_dout;

        p_puc_rst = int'(puc_rst);
        p_per_addr = int'(per_addr);
        p_per_en = int'(per_en);
        p_per_we = int'(per_we);
        p_per_din = int'(per_din);
        p_per_dout = 0;
        s = q;
        s.write_mask = 0;
        res.data = word(0);
        res.err = RESP_OKAY;
        if ((p_puc_rst == 1)) begin
            s = reset_state();
        end else begin

            // BackBone addresses 16-bit words. Unselected devices drive zero.
            // The word-address LSB selects the low or high half of the RAM word.
            if (p_per_en == 1) begin
                addr = shl(word(p_per_addr), 1);
                high = field(addr, 1, 1);
                if (p_per_we == 0) begin
                    access_ram(s, ram, addr, 0, word(0), 3 * pow2(2 * high), res);
                    p_per_dout = field(res.data, 16 * high, 16);
                end else begin
                    // The native interface has no error response; unmapped writes are ignored.
                    access_ram(s, ram, addr, 1, shl(word(p_per_din), 16 * high),
                               p_per_we * pow2(2 * high), res);
                end
            end
        end

        // Publish the updated state and interface outputs.
        next_state = s;
        per_dout = p_per_dout[16 - 1:0];
    end

    // Commit the next state on the clock edge and apply the interface reset.
    always_ff @(posedge mclk or posedge puc_rst) begin
        if (puc_rst == 1'b1)
            q <= reset_state();
        else
            q <= next_state;
    end
endmodule
