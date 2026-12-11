// Cycle-based 2D mesh with memory-mapped endpoints on TileLink UL.
// Each single-flit packet carries a 32-bit payload and source and destination tile IDs.

module peripheral_noc_tl #(
    parameter int MESH_X             = 2,
    parameter int MESH_Y             = 2,
    parameter int SOURCE_WIDTH       = 4,
    parameter logic [31:0] BASE_ADDR = 32'h00000000
) (
    input logic clk,
    input logic rst,

    // Level interrupt from any enabled receive mailbox.
    output logic irq,

    // TileLink request channel (A).
    input logic a_valid,
    output logic a_ready,
    input logic [2:0] a_opcode,
    input logic [2:0] a_param,
    input logic [2:0] a_size,
    input logic [SOURCE_WIDTH - 1:0] a_source,
    input logic [31:0] a_address,
    input logic [3:0] a_mask,
    input logic [31:0] a_data,
    input logic a_corrupt,

    // TileLink response channel (D).
    output logic d_valid,
    input logic d_ready,
    output logic [2:0] d_opcode,
    output logic [1:0] d_param,
    output logic [2:0] d_size,
    output logic [SOURCE_WIDTH - 1:0] d_source,
    output logic d_sink,
    output logic d_denied,
    output logic [31:0] d_data,
    output logic d_corrupt
);
    typedef logic [31:0] word_t;

    localparam int NODES       = MESH_X * MESH_Y;
    localparam int TILE_STRIDE = 32;
    localparam int WINDOW_SIZE = NODES * TILE_STRIDE;

    // Each tile occupies 32 bytes at BASE_ADDR + 32 * (x + y * MESH_X).
    // Write TX_DATA and TX_DEST, then write one to COMMAND bit 0 to inject.
    // Poll STATUS or enable the receive interrupt. Read RX_SOURCE before RX_DATA.
    // An invalid destination or a command issued while TX is busy is rejected.
    localparam int REG_TX_DATA    =  0;  // R/W: staged 32-bit payload.
    localparam int REG_TX_DEST    =  4;  // R/W: destination tile number.
    localparam int REG_COMMAND    =  8;  // W: bit 0 injects; reads return zero.
    localparam int REG_RX_DATA    = 12;  // R: consumes the receive mailbox.
    localparam int REG_RX_SOURCE  = 16;  // R: source tile of the last arrival.
    localparam int REG_STATUS     = 20;  // R: bit 0 TX ready, bit 1 RX valid.
    localparam int REG_IRQ_ENABLE = 24;  // R/W: bit 0 enables RX valid interrupt.
    localparam int REG_NODE_INFO  = 28;  // R: tile, X size, Y size in bytes 0, 1, 2.

    localparam int RESP_OKAY   = 0;
    localparam int RESP_SLVERR = 2;
    localparam int RESP_DECERR = 3;

    // One input slot per direction of travel, plus a local injection slot.
    localparam int LOCAL = 0;
    localparam int EAST  = 1;
    localparam int WEST  = 2;
    localparam int NORTH = 3;
    localparam int SOUTH = 4;
    localparam int PORTS = 5;

    typedef struct packed {
        logic valid;
        logic [7:0] source;
        logic [7:0] destination;
        word_t data;
    } packet_t;

    typedef struct packed {
        word_t tx_data;
        logic [7:0] tx_dest;
        logic irq_enable;
        logic [2:0] grant_start;
        packet_t rx;
    } endpoint_t;

    typedef struct packed {
        packet_t [NODES-1:0][PORTS-1:0] inputs;
        endpoint_t [NODES-1:0] endpoint;

        // Transaction state for the bus interface.
        // Buffered TileLink D-channel response.
        logic signed [31:0] d_pending;
        logic signed [31:0] d_op;
        logic signed [31:0] d_sz;
        logic signed [31:0] d_src;
        logic signed [31:0] d_error;
        word_t d_value;
        logic signed [31:0] d_bad;
    } state_t;

    typedef struct packed {
        word_t data;
        int err;
    } result_t;

    // Bus protocol encodings.
    localparam int TL_PUT_FULL        = 0;
    localparam int TL_PUT_PARTIAL     = 1;
    localparam int TL_GET             = 4;
    localparam int TL_ACCESS_ACK      = 0;
    localparam int TL_ACCESS_ACK_DATA = 1;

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

    // Return a byte displacement only for addresses inside the complete tile window.
    function automatic int decode(input word_t addr);
        word_t delta;
        delta = addr - BASE_ADDR;
        if (delta >= word(WINDOW_SIZE))
            return -1;
        return int'(delta);
    endfunction

    function automatic bit irq_active(input state_t s);
        for (int tile = 0; tile < NODES; tile++) begin
            if (s.endpoint[tile].irq_enable && s.endpoint[tile].rx.valid)
                return 1'b1;
        end
        return 1'b0;
    endfunction

    // Inspect a register without consuming a receive mailbox.
    function automatic word_t peek_reg(input state_t s, input int tile, input int addr);
        case (addr)
            REG_TX_DATA:    return s.endpoint[tile].tx_data;
            REG_TX_DEST:    return word(int'(s.endpoint[tile].tx_dest));
            REG_RX_DATA:    return s.endpoint[tile].rx.valid ? s.endpoint[tile].rx.data : '0;
            REG_RX_SOURCE:  return word(int'(s.endpoint[tile].rx.source));
            REG_STATUS:     return {30'b0, s.endpoint[tile].rx.valid, !s.inputs[tile][LOCAL].valid};
            REG_IRQ_ENABLE: return word(int'(s.endpoint[tile].irq_enable));
            REG_NODE_INFO:  return word(tile | (MESH_X << 8) | (MESH_Y << 16));
            default:        return '0;
        endcase
    endfunction

    // Apply one register access. Rejected writes leave the endpoint unchanged.
    task automatic access_reg(
        inout state_t s,
        input word_t addr,
        input int wr,
        input word_t data,
        input int mask,
        output result_t result
    );
        int delta, tile, offset;
        word_t enabled, value;
        result = '{data: '0, err: RESP_OKAY};
        delta = decode(addr);
        if (delta < 0) begin
            result.err = RESP_DECERR;
            return;
        end
        tile = delta / TILE_STRIDE;
        offset = (delta % TILE_STRIDE) & ~3;
        enabled = byte_mask(mask);

        if (wr == 0) begin
            result.data = peek_reg(s, tile, offset) & enabled;
            if ((offset == REG_RX_DATA) && (mask != 0))
                s.endpoint[tile].rx.valid = 1'b0;
            return;
        end
        if (mask == 0)
            return;

        value = (peek_reg(s, tile, offset) & ~enabled) | (data & enabled);
        case (offset)
            REG_TX_DATA: s.endpoint[tile].tx_data = value;
            REG_TX_DEST: begin
                if (value >= word(NODES))
                    result.err = RESP_SLVERR;
                else
                    s.endpoint[tile].tx_dest = value[7:0];
            end
            REG_COMMAND: begin
                if (value[0]) begin
                    if (s.inputs[tile][LOCAL].valid) begin
                        result.err = RESP_SLVERR;
                    end else begin
                        s.inputs[tile][LOCAL] = '{valid: 1'b1, source: 8'(tile),
                            destination: s.endpoint[tile].tx_dest, data: s.endpoint[tile].tx_data};
                    end
                end
            end
            REG_IRQ_ENABLE: s.endpoint[tile].irq_enable = value[0];
            default: result.err = RESP_SLVERR;
        endcase
    endtask

    // Route in X before Y. North increases Y in the mesh coordinate system.
    function automatic int route(input int tile, input int destination);
        if ((destination % MESH_X) > (tile % MESH_X)) return EAST;
        if ((destination % MESH_X) < (tile % MESH_X)) return WEST;
        if (destination > tile) return NORTH;
        if (destination < tile) return SOUTH;
        return LOCAL;
    endfunction

    // Each router grants at most one eligible input per cycle in round-robin order.
    // Read slot availability after MMIO and before routing so a packet moves at most one hop.
    task automatic tick_mesh(inout state_t s);
        state_t current;
        int port_id, direction, neighbor;
        packet_t packet;
        bit granted;
        current = s;
        for (int tile = 0; tile < NODES; tile++) begin
            granted = 1'b0;
            for (int choice = 0; choice < PORTS; choice++) begin
                port_id = (int'(current.endpoint[tile].grant_start) + choice) % PORTS;
                packet = current.inputs[tile][port_id];
                if (!granted && packet.valid) begin
                    direction = route(tile, int'(packet.destination));
                    case (direction)
                        EAST:    neighbor = tile + 1;
                        WEST:    neighbor = tile - 1;
                        NORTH:   neighbor = tile + MESH_X;
                        SOUTH:   neighbor = tile - MESH_X;
                        default: neighbor = tile;
                    endcase

                    // Each direction slot has exactly one upstream writer.
                    if (direction == LOCAL) begin
                        if (!current.endpoint[tile].rx.valid) begin
                            s.endpoint[tile].rx = packet;
                            granted = 1'b1;
                        end
                    end else if (!current.inputs[neighbor][direction].valid) begin
                        s.inputs[neighbor][direction] = packet;
                        granted = 1'b1;
                    end
                    if (granted) begin
                        s.inputs[tile][port_id].valid = 1'b0;
                        s.endpoint[tile].grant_start = 3'((port_id + 1) % PORTS);
                    end
                end
            end
        end
    endtask

    function automatic state_t reset_state();
        return '0;
    endfunction

    state_t q, next_state;

    // Validate the mesh geometry and the complete MMIO window.
    initial begin
        assert (MESH_X >= 1 && MESH_X <= 16 && MESH_Y >= 1 && MESH_Y <= 16)
            else $fatal(1, "Mesh dimensions must be between 1 and 16");
        assert (BASE_ADDR[1:0] == 2'b00)
            else $fatal(1, "BASE_ADDR must be word aligned");
        assert (33'(BASE_ADDR) + 33'(WINDOW_SIZE) <= 33'h100000000)
            else $fatal(1, "Mesh register window exceeds the address space");
        assert (SOURCE_WIDTH >= 1 && SOURCE_WIDTH <= 16)
            else $fatal(1, "SOURCE_WIDTH must be between 1 and 16");
    end

    // Drive bus and interrupt outputs and compute the next state from the current clock cycle.
    always_comb begin : next_logic
        state_t s;
        result_t res;
        int mask;
        bit valid;
        int p_rst;
        int p_irq;
        int p_a_valid;
        int p_a_ready;
        int p_a_opcode;
        int p_a_param;
        int p_a_size;
        int p_a_source;
        word_t p_a_address;
        int p_a_mask;
        word_t p_a_data;
        int p_a_corrupt;
        int p_d_valid;
        int p_d_ready;
        int p_d_opcode;
        int p_d_param;
        int p_d_size;
        int p_d_source;
        int p_d_sink;
        int p_d_denied;
        word_t p_d_data;
        int p_d_corrupt;

        p_rst = int'(rst);
        p_irq = 0;
        p_a_valid = int'(a_valid);
        p_a_ready = 0;
        p_a_opcode = int'(a_opcode);
        p_a_param = int'(a_param);
        p_a_size = int'(a_size);
        p_a_source = int'(a_source);
        p_a_address = a_address;
        p_a_mask = int'(a_mask);
        p_a_data = a_data;
        p_a_corrupt = int'(a_corrupt);
        p_d_valid = 0;
        p_d_ready = int'(d_ready);
        p_d_opcode = 0;
        p_d_param = 0;
        p_d_size = 0;
        p_d_source = 0;
        p_d_sink = 0;
        p_d_denied = 0;
        p_d_data = word(0);
        p_d_corrupt = 0;
        s = q;
        res.data = word(0);
        res.err = RESP_OKAY;
        if ((p_rst == 1)) begin
            s = reset_state();
        end else begin
            p_irq = int'(irq_active(s));

            // Buffer one D-channel response and keep it stable under backpressure.
            if ((s.d_pending == 0)) begin
                p_a_ready = 1;
            end
            p_d_valid = s.d_pending;
            p_d_opcode = s.d_op;
            p_d_size = s.d_sz;
            p_d_source = s.d_src;
            p_d_denied = s.d_error;
            p_d_data = s.d_value;
            p_d_corrupt = s.d_bad;
            if (((p_d_valid == 1) && (p_d_ready == 1))) begin
                s.d_pending = 0;
            end

            // Check request opcode, size, alignment, byte mask, and integrity before access.
            if (((p_a_valid == 1) && (p_a_ready == 1))) begin
                mask = lanes(p_a_address, p_a_size);
                valid = ((mask != 0) && (p_a_param == 0) && (p_a_corrupt == 0));
                s.d_op = TL_ACCESS_ACK;
                if ((p_a_opcode == TL_GET)) begin
                    s.d_op = TL_ACCESS_ACK_DATA;
                end
                if (((p_a_opcode == TL_GET) || (p_a_opcode == TL_PUT_FULL))) begin
                    if ((p_a_mask != mask)) begin
                        valid = 1'b0;
                    end
                end else begin
                    if ((p_a_opcode == TL_PUT_PARTIAL)) begin
                        if ((iand(p_a_mask, (15 - mask)) != 0)) begin
                            valid = 1'b0;
                        end
                    end else begin
                        valid = 1'b0;
                    end
                end
                res.err = RESP_SLVERR;
                res.data = word(0);
                if (valid) begin
                    if ((p_a_opcode == TL_GET)) begin
                        access_reg(s, p_a_address, 0, word(0), mask, res);
                    end else begin
                        access_reg(s, p_a_address, 1, p_a_data, p_a_mask, res);
                    end
                end

                // Save the response and mark failed GET data as corrupt.
                s.d_pending = 1;
                s.d_sz = p_a_size;
                s.d_src = p_a_source;
                s.d_value = res.data;
                s.d_error = 0;
                s.d_bad = 0;
                if ((res.err != RESP_OKAY)) begin
                    s.d_error = 1;
                    if ((p_a_opcode == TL_GET)) begin
                        s.d_bad = 1;
                    end
                end
            end

            // Advance the mesh after applying any register access for this cycle.
            tick_mesh(s);
        end

        // Publish the updated state and interface outputs.
        next_state = s;
        irq = (p_irq != 0);
        a_ready = (p_a_ready != 0);
        d_valid = (p_d_valid != 0);
        d_opcode = p_d_opcode[3 - 1:0];
        d_param = p_d_param[2 - 1:0];
        d_size = p_d_size[3 - 1:0];
        d_source = p_d_source[SOURCE_WIDTH - 1:0];
        d_sink = (p_d_sink != 0);
        d_denied = (p_d_denied != 0);
        d_data = p_d_data;
        d_corrupt = (p_d_corrupt != 0);
    end

    // Commit the next state on the clock edge and apply the interface reset.
    always_ff @(posedge clk or posedge rst) begin
        if (rst == 1'b1)
            q <= reset_state();
        else
            q <= next_state;
    end
endmodule
