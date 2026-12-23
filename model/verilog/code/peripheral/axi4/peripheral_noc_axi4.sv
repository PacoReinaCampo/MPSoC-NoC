// Cycle-based 2D mesh with memory-mapped endpoints on AXI4.
// Each single-flit packet carries a 32-bit payload and source and destination tile IDs.

module peripheral_noc_axi4 #(
  // Mesh extents determine the number of addressable tiles.
  parameter int          MESH_X    = 2,
  parameter int          MESH_Y    = 2,
  parameter int          ID_WIDTH  = 4,
  parameter logic [31:0] BASE_ADDR = 32'h00000000
) (
  // Clock and reset for this interface.
  input logic aclk,
  input logic aresetn,

  // Level interrupt from any enabled receive mailbox.
  output logic irq,

  // AXI4 write address channel (AW).
  input  logic [ID_WIDTH - 1:0] awid,
  input  logic [          31:0] awaddr,
  input  logic [           7:0] awlen,
  input  logic [           2:0] awsize,
  input  logic [           1:0] awburst,
  input  logic                  awlock,
  input  logic [           3:0] awcache,
  input  logic [           2:0] awprot,
  input  logic [           3:0] awqos,
  input  logic [           3:0] awregion,
  input  logic                  awvalid,
  output logic                  awready,

  // AXI4 write data channel (W).
  input  logic [31:0] wdata,
  input  logic [ 3:0] wstrb,
  input  logic        wlast,
  input  logic        wvalid,
  output logic        wready,

  // AXI4 write response channel (B).
  output logic [ID_WIDTH - 1:0] bid,
  output logic [           1:0] bresp,
  output logic                  bvalid,
  input  logic                  bready,

  // AXI4 read address channel (AR).
  input  logic [ID_WIDTH - 1:0] arid,
  input  logic [          31:0] araddr,
  input  logic [           7:0] arlen,
  input  logic [           2:0] arsize,
  input  logic [           1:0] arburst,
  input  logic                  arlock,
  input  logic [           3:0] arcache,
  input  logic [           2:0] arprot,
  input  logic [           3:0] arqos,
  input  logic [           3:0] arregion,
  input  logic                  arvalid,
  output logic                  arready,

  // AXI4 read data channel (R).
  output logic [ID_WIDTH - 1:0] rid,
  output logic [          31:0] rdata,
  output logic [           1:0] rresp,
  output logic                  rlast,
  output logic                  rvalid,
  input  logic                  rready
);
  // Tile count and byte span of the register window.
  localparam int NODES = MESH_X * MESH_Y;
  localparam int TILE_STRIDE = 32;
  localparam int WINDOW_SIZE = NODES * TILE_STRIDE;

  // Each tile occupies 32 bytes at BASE_ADDR + 32 * (x + y * MESH_X).
  // Write TX_DATA and TX_DEST, then write one to COMMAND bit 0 to inject.
  // Poll STATUS or enable the receive interrupt. Read RX_SOURCE before RX_DATA.
  // An invalid destination or a command issued while TX is busy is rejected.
  localparam int REG_TX_DATA = 0;  // R/W: staged 32-bit payload.
  localparam int REG_TX_DEST = 4;  // R/W: destination tile number.
  localparam int REG_COMMAND = 8;  // W: bit 0 injects; reads return zero.
  localparam int REG_RX_DATA = 12;  // R: consumes the receive mailbox.
  localparam int REG_RX_SOURCE = 16;  // R: source tile of the last arrival.
  localparam int REG_STATUS = 20;  // R: bit 0 TX ready, bit 1 RX valid.
  localparam int REG_IRQ_ENABLE = 24;  // R/W: bit 0 enables RX valid interrupt.
  localparam int REG_NODE_INFO = 28;  // R: tile, X size, Y size in bytes 0, 1, 2.

  localparam int RESP_OKAY = 0;
  localparam int RESP_SLVERR = 2;
  localparam int RESP_DECERR = 3;

  // One input slot per direction of travel, plus a local injection slot.
  localparam int LOCAL = 0;
  localparam int EAST = 1;
  localparam int WEST = 2;
  localparam int NORTH = 3;
  localparam int SOUTH = 4;
  localparam int PORTS = 5;

  // Bus protocol encodings.
  localparam int AXI_FIXED = 0;
  localparam int AXI_INCR = 1;
  localparam int AXI_WRAP = 2;

  // Use a 32-bit word for data and address calculations.
  typedef logic [31:0] word_t;

  // Keep source, destination and payload together while routing.
  typedef struct packed {
    // A valid packet carries the source, destination and payload together.
    logic valid;
    logic [7:0] source;
    logic [7:0] destination;
    word_t data;
  } packet_t;

  // Combine transmit staging and the receive mailbox for one tile.
  typedef struct packed {
    // Per-tile transmit staging, arbitration and receive mailbox state.
    word_t tx_data;
    logic [7:0] tx_dest;
    logic irq_enable;
    logic [2:0] grant_start;
    packet_t rx;
  } endpoint_t;

  // Group all registered mesh and bus state for a cycle update.
  typedef struct packed {
    // Packet slots and endpoint registers indexed by tile.
    packet_t [NODES-1:0][PORTS-1:0] inputs;
    endpoint_t [NODES-1:0] endpoint;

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

  // Return read data together with the response code.
  typedef struct packed {
    // Returned word and completion status for a bus access.
    word_t data;
    int err;
  } result_t;

  // Current and proposed state of the reference target.
  state_t q;
  state_t next_state;

  // Convert an integer to the model word width.
  function automatic word_t word(
  // Integer value to represent as a 32-bit word.
                                 input int n);
    return word_t'(n);
  endfunction

  // Shift a word left by a bit count.
  function automatic word_t shl(input word_t v,  // Word to shift or extract bits from.
                                input int n);
    return v << n;
  endfunction

  // Construct a power of two by shifting the low bit.
  function automatic int pow2(
  // Shift count for the single set bit.
                              input int n);
    return 32'd1 << n;
  endfunction

  // Extract a contiguous unsigned field by bit position and width.
  function automatic int field(input word_t v,  // Word to shift or extract bits from.
                               input int lo,  // Least significant bit to extract.
                               input int width);
    return int'((v >> lo) & ((32'h1 << width) - 1));
  endfunction

  // Return the selected integer bit as zero or one.
  function automatic int bitval(input int n,  // Integer whose selected bit is tested.
                                input int k);
    return (n >> k) & 1;
  endfunction

  // Test whether the selected integer bit is set.
  function automatic bit has(input int n,  // Integer whose selected bit is tested.
                             input int k);
    return bitval(n, k) == 1;
  endfunction

  // Expand each byte enable into eight mask bits.
  function automatic word_t byte_mask(
  // One enable bit per byte lane.
                                      input int m);
    // Accumulate the expanded byte mask one lane at a time.
    word_t v;
    v = word(0);
    for (int k = 0; k < 4; k++) begin
      if (has(m, k)) begin
        v = (v | shl(word(255), (8 * k)));
      end
    end
    return v;
  endfunction

  // Apply a bitwise AND to two integer operands.
  function automatic int iand(input int a,  // First operand for the bit mask.
                              input int b);
    return a & b;
  endfunction

  // Decode aligned byte enables, returning zero for an invalid access.
  function automatic int lanes(input word_t addr,  // Address of the transfer.
                               input int size);
    // Byte offset and transfer length within the word.
    int lo;
    int n;
    if (((size < 0) || (size > 2))) begin
      return 0;
    end
    lo = field(addr, 0, 2);
    n  = pow2(size);
    if ((iand(lo, (n - 1)) != 0)) begin
      return 0;
    end
    return ((pow2(n) - 1) * pow2(lo));
  endfunction

  // Check whether the requested burst satisfies the target restrictions.
  function automatic bit burst_ok(input word_t addr,  // Address of the transfer.
                                  input int count,  // Number of beats in the burst.
                                  input int size,  // Size code in powers of two bytes.
                                  input int burst,  // Burst address mode.
                                  input int lock_bit);
    // Address increment in bytes for this burst.
    int step;
    int low;
    if (((lanes(addr, size) == 0) || (lock_bit != 0) || (burst > 2))) begin
      return 1'b0;
    end
    step = pow2(size);
    low  = field(addr, 0, 12);
    if ((burst == AXI_FIXED)) begin
      return ((count <= 16) && ((low + step) <= 4096));
    end
    if ((burst == AXI_INCR)) begin
      return ((low + (count * step)) <= 4096);
    end
    return ((count == 2) || (count == 4) || (count == 8) || (count == 16));
  endfunction

  // Compute the next beat address for the requested burst type.
  function automatic word_t burst_next(input word_t addr,  // Address of the transfer.
                                       input int count,  // Number of beats in the burst.
                                       input int size,  // Size code in powers of two bytes.
                                       input int burst);
    // Address increment in bytes for this burst.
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

  // Return a byte displacement only for addresses inside the complete tile window.
  function automatic int decode(
  // Byte address on the bus.
                                input word_t addr);
    // Offset from the configured base address.
    word_t delta;
    delta = addr - BASE_ADDR;
    if (delta >= word(WINDOW_SIZE)) return -1;
    return int'(delta);
  endfunction

  // Check all receive mailboxes for an enabled interrupt.
  function automatic bit irq_active(
  // Snapshot of all tile mailboxes.
                                    input state_t s);
    for (int tile = 0; tile < NODES; tile++) begin
      if (s.endpoint[tile].irq_enable && s.endpoint[tile].rx.valid) return 1'b1;
    end
    return 1'b0;
  endfunction

  // Inspect a register without consuming a receive mailbox.
  function automatic word_t peek_reg(input state_t s,  // Transaction and endpoint state.
                                     input int tile,  // Tile containing the selected register.
                                     input int addr);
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
  task automatic access_reg(inout state_t s,  // Transaction and endpoint state.
                            input word_t addr,  // Address of the transfer.
                            input int wr,  // Select a write instead of a read.
                            input word_t data,  // Transfer payload.
                            input int mask,  // One write or read enable per byte.
                            output result_t result);
    // Offset from the configured base address.
    int    delta;
    int    tile;
    int    offset;
    word_t enabled;
    word_t value;
    result = '{data: '0, err: RESP_OKAY};
    delta  = decode(addr);
    if (delta < 0) begin
      result.err = RESP_DECERR;
      return;
    end
    tile    = delta / TILE_STRIDE;
    offset  = (delta % TILE_STRIDE) & ~3;
    enabled = byte_mask(mask);

    if (wr == 0) begin
      result.data = peek_reg(s, tile, offset) & enabled;
      if ((offset == REG_RX_DATA) && (mask != 0)) s.endpoint[tile].rx.valid = 1'b0;
      return;
    end
    if (mask == 0) return;

    value = (peek_reg(s, tile, offset) & ~enabled) | (data & enabled);
    case (offset)
      REG_TX_DATA:    s.endpoint[tile].tx_data = value;
      REG_TX_DEST: begin
        if (value >= word(NODES)) result.err = RESP_SLVERR;
        else s.endpoint[tile].tx_dest = value[7:0];
      end
      REG_COMMAND: begin
        if (value[0]) begin
          if (s.inputs[tile][LOCAL].valid) begin
            result.err = RESP_SLVERR;
          end else begin
            s.inputs[tile][LOCAL] = '{
              valid: 1'b1,
              source: 8'(tile),
              destination: s.endpoint[tile].tx_dest,
              data: s.endpoint[tile].tx_data
            };
          end
        end
      end
      REG_IRQ_ENABLE: s.endpoint[tile].irq_enable = value[0];
      default:        result.err = RESP_SLVERR;
    endcase
  endtask

  // Route in X before Y. North increases Y in the mesh coordinate system.
  function automatic int route(input int tile,  // Source tile index.
                               input int destination);
    if ((destination % MESH_X) > (tile % MESH_X)) return EAST;
    if ((destination % MESH_X) < (tile % MESH_X)) return WEST;
    if (destination > tile) return NORTH;
    if (destination < tile) return SOUTH;
    return LOCAL;
  endfunction

  // Each router grants at most one eligible input per cycle in round-robin order.
  // Read slot availability after MMIO and before routing so a packet moves at most one hop.
  task automatic tick_mesh(
  // Update the packet slots and endpoints in place.
                           inout state_t s);
    // Snapshot of packet and endpoint state before routing this cycle.
    state_t  current;
    int      port_id;
    int      direction;
    int      neighbor;
    packet_t packet;
    bit      granted;
    current = s;
    for (int tile = 0; tile < NODES; tile++) begin
      granted = 1'b0;
      for (int choice = 0; choice < PORTS; choice++) begin
        port_id = (int'(current.endpoint[tile].grant_start) + choice) % PORTS;
        packet  = current.inputs[tile][port_id];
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
              granted             = 1'b1;
            end
          end else if (!current.inputs[neighbor][direction].valid) begin
            s.inputs[neighbor][direction] = packet;
            granted                       = 1'b1;
          end
          if (granted) begin
            s.inputs[tile][port_id].valid = 1'b0;
            s.endpoint[tile].grant_start  = 3'((port_id + 1) % PORTS);
          end
        end
      end
    end
  endtask

  // Build the cleared transaction state used during reset.
  function automatic state_t reset_state();
    return '0;
  endfunction

  // Validate the mesh geometry and the complete MMIO window.
  initial begin : p_check_parameters
    a_mesh_bounds :
    assert (MESH_X >= 1 && MESH_X <= 16 && MESH_Y >= 1 && MESH_Y <= 16)
    else $fatal(1, "Mesh dimensions must be between 1 and 16");
    a_base_alignment :
    assert (BASE_ADDR[1:0] == 2'b00)
    else $fatal(1, "BASE_ADDR must be word aligned");
    a_address_window :
    assert (33'(BASE_ADDR) + 33'(WINDOW_SIZE) <= 33'h100000000)
    else $fatal(1, "Mesh register window exceeds the address space");
    a_id_width :
    assert (ID_WIDTH >= 1 && ID_WIDTH <= 16)
    else $fatal(1, "ID_WIDTH must be between 1 and 16");
  end

  // Drive bus and interrupt outputs and compute the next state from the current clock cycle.
  always_comb begin : p_next_logic
    // Working copy of the transaction state for this update.
    state_t  s;
    result_t res;
    int      expected;
    int      mask;
    int      p_aresetn;
    int      p_irq;
    int      p_awid;
    word_t   p_awaddr;
    int      p_awlen;
    int      p_awsize;
    int      p_awburst;
    int      p_awlock;
    int      p_awcache;
    int      p_awprot;
    int      p_awqos;
    int      p_awregion;
    int      p_awvalid;
    int      p_awready;
    word_t   p_wdata;
    int      p_wstrb;
    int      p_wlast;
    int      p_wvalid;
    int      p_wready;
    int      p_bid;
    int      p_bresp;
    int      p_bvalid;
    int      p_bready;
    int      p_arid;
    word_t   p_araddr;
    int      p_arlen;
    int      p_arsize;
    int      p_arburst;
    int      p_arlock;
    int      p_arcache;
    int      p_arprot;
    int      p_arqos;
    int      p_arregion;
    int      p_arvalid;
    int      p_arready;
    int      p_rid;
    word_t   p_rdata;
    int      p_rresp;
    int      p_rlast;
    int      p_rvalid;
    int      p_rready;

    p_aresetn  = int'(aresetn);
    p_irq      = 0;
    p_awid     = int'(awid);
    p_awaddr   = awaddr;
    p_awlen    = int'(awlen);
    p_awsize   = int'(awsize);
    p_awburst  = int'(awburst);
    p_awlock   = int'(awlock);
    p_awcache  = int'(awcache);
    p_awprot   = int'(awprot);
    p_awqos    = int'(awqos);
    p_awregion = int'(awregion);
    p_awvalid  = int'(awvalid);
    p_awready  = 0;
    p_wdata    = wdata;
    p_wstrb    = int'(wstrb);
    p_wlast    = int'(wlast);
    p_wvalid   = int'(wvalid);
    p_wready   = 0;
    p_bid      = 0;
    p_bresp    = 0;
    p_bvalid   = 0;
    p_bready   = int'(bready);
    p_arid     = int'(arid);
    p_araddr   = araddr;
    p_arlen    = int'(arlen);
    p_arsize   = int'(arsize);
    p_arburst  = int'(arburst);
    p_arlock   = int'(arlock);
    p_arcache  = int'(arcache);
    p_arprot   = int'(arprot);
    p_arqos    = int'(arqos);
    p_arregion = int'(arregion);
    p_arvalid  = int'(arvalid);
    p_arready  = 0;
    p_rid      = 0;
    p_rdata    = word(0);
    p_rresp    = 0;
    p_rlast    = 0;
    p_rvalid   = 0;
    p_rready   = int'(rready);
    s          = q;
    res.data   = word(0);
    res.err    = RESP_OKAY;
    if ((p_aresetn == 0)) begin
      s = reset_state();
    end else begin
      p_irq = int'(irq_active(s));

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
      p_bid    = s.b_ident;
      p_bresp  = s.b_error;
      p_rvalid = s.r_pending;
      p_rid    = s.r_ident;
      p_rdata  = s.r_value;
      p_rresp  = s.r_error;
      p_rlast  = s.r_last;
      if (((p_bvalid == 1) && (p_bready == 1))) begin
        s.b_pending = 0;
      end
      if (((p_rvalid == 1) && (p_rready == 1))) begin
        s.r_pending = 0;
      end

      // Capture independent AW, W, and AR handshakes.
      if (((p_awready == 1) && (p_awvalid == 1))) begin
        s.aw_active  = 1;
        s.aw_address = p_awaddr;
        s.aw_count   = (p_awlen + 1);
        s.aw_left    = s.aw_count;
        s.aw_size    = p_awsize;
        s.aw_burst   = p_awburst;
        s.aw_ident   = p_awid;
        s.aw_error   = RESP_OKAY;
        s.aw_bad     = 0;
        if ((!burst_ok(p_awaddr, s.aw_count, p_awsize, p_awburst, p_awlock))) begin
          s.aw_bad   = 1;
          s.aw_error = RESP_SLVERR;
        end
      end
      if (((p_wready == 1) && (p_wvalid == 1))) begin
        s.w_pending = 1;
        s.w_value   = p_wdata;
        s.w_mask    = p_wstrb;
        s.w_last    = p_wlast;
      end
      if (((p_arready == 1) && (p_arvalid == 1))) begin
        s.ar_active  = 1;
        s.ar_address = p_araddr;
        s.ar_count   = (p_arlen + 1);
        s.ar_left    = s.ar_count;
        s.ar_size    = p_arsize;
        s.ar_burst   = p_arburst;
        s.ar_ident   = p_arid;
        s.ar_bad     = 0;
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
            access_reg(s, s.aw_address, 1, s.w_value, s.w_mask, res);
            if ((res.err > s.aw_error)) begin
              s.aw_error = res.err;
            end
          end
        end
        s.w_pending = 0;
        s.aw_left   = (s.aw_left - 1);
        if (((expected == 1) || (s.w_last == 1))) begin
          s.b_pending = 1;
          s.b_ident   = s.aw_ident;
          s.b_error   = s.aw_error;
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
            access_reg(s, s.ar_address, 0, word(0), lanes(s.ar_address, s.ar_size), res);
            s.r_value = res.data;
            s.r_error = res.err;
          end
          s.r_ident   = s.ar_ident;
          s.r_pending = 1;
          s.r_last    = 0;
          s.ar_left   = (s.ar_left - 1);
          if ((s.ar_left == 0)) begin
            s.r_last    = 1;
            s.ar_active = 0;
          end else begin
            s.ar_address = burst_next(s.ar_address, s.ar_count, s.ar_size, s.ar_burst);
          end
        end
      end

      // Advance the mesh after applying any register access for this cycle.
      tick_mesh(s);
    end

    // Publish the updated state and interface outputs.
    next_state = s;
    irq        = (p_irq != 0);
    awready    = (p_awready != 0);
    wready     = (p_wready != 0);
    bid        = p_bid[ID_WIDTH-1:0];
    bresp      = p_bresp[2-1:0];
    bvalid     = (p_bvalid != 0);
    arready    = (p_arready != 0);
    rid        = p_rid[ID_WIDTH-1:0];
    rdata      = p_rdata;
    rresp      = p_rresp[2-1:0];
    rlast      = (p_rlast != 0);
    rvalid     = (p_rvalid != 0);
  end

  // Commit the next state on the clock edge and apply the interface reset.
  always_ff @(posedge aclk or negedge aresetn) begin : p_registers
    if (aresetn == 1'b0) q <= reset_state();
    else q <= next_state;
  end
endmodule
