// Cycle-based 2D mesh with memory-mapped endpoints on APB4.
// Each single-flit packet carries a 32-bit payload and source and destination tile IDs.

module peripheral_noc_apb4 #(
  // Mesh extents determine the number of addressable tiles.
  parameter int          MESH_X    = 2,
  parameter int          MESH_Y    = 2,
  parameter logic [31:0] BASE_ADDR = 32'h00000000
) (
  // Clock and reset for this interface.
  input logic pclk,
  input logic presetn,

  // Level interrupt from any enabled receive mailbox.
  output logic irq,

  // APB4 bus interface.
  input  logic        psel,
  input  logic        penable,
  input  logic [31:0] paddr,
  input  logic        pwrite,
  input  logic [ 2:0] pprot,
  input  logic [31:0] pwdata,
  input  logic [ 3:0] pstrb,
  output logic [31:0] prdata,
  output logic        pready,
  output logic        pslverr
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
    // Saved APB4 setup phase and byte strobes.
    logic signed [31:0] setup;
    word_t address;
    logic signed [31:0] wr;
    word_t value;
    logic signed [31:0] mask;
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
  end

  // Drive bus and interrupt outputs and compute the next state from the current clock cycle.
  always_comb begin : p_next_logic
    // Working copy of the transaction state for this update.
    state_t  s;
    result_t res;
    int      mask;
    int      p_presetn;
    int      p_irq;
    int      p_psel;
    int      p_penable;
    word_t   p_paddr;
    int      p_pwrite;
    int      p_pprot;
    word_t   p_pwdata;
    int      p_pstrb;
    word_t   p_prdata;
    int      p_pready;
    int      p_pslverr;

    p_presetn = int'(presetn);
    p_irq     = 0;
    p_psel    = int'(psel);
    p_penable = int'(penable);
    p_paddr   = paddr;
    p_pwrite  = int'(pwrite);
    p_pprot   = int'(pprot);
    p_pwdata  = pwdata;
    p_pstrb   = int'(pstrb);
    p_prdata  = word(0);
    p_pready  = 0;
    p_pslverr = 0;
    s         = q;
    res.data  = word(0);
    res.err   = RESP_OKAY;
    if ((p_presetn == 0)) begin
      s = reset_state();
    end else begin
      p_irq = int'(irq_active(s));

      // Capture SETUP and commit only in the ACCESS phase.
      // PPROT is accepted without enforcing an access policy.
      if ((p_psel == 0)) begin
        s.setup = 0;
      end else begin
        if ((p_penable == 0)) begin
          s.setup   = 1;
          s.address = p_paddr;
          s.wr      = p_pwrite;
          s.value   = p_pwdata;
          s.mask    = p_pstrb;
        end else begin
          // Complete ACCESS from the saved SETUP values and return any access error.
          p_pready = 1;
          if (((s.setup == 0) || (lanes(s.address, 2) == 0))) begin
            p_pslverr = 1;
          end else begin
            mask = s.mask;
            if ((s.wr == 0)) begin
              mask = 15;
            end
            access_reg(s, s.address, s.wr, s.value, mask, res);
            p_prdata = res.data;
            if ((res.err != RESP_OKAY)) begin
              p_pslverr = 1;
            end
          end
          s.setup = 0;
        end
      end

      // Advance the mesh after applying any register access for this cycle.
      tick_mesh(s);
    end

    // Publish the updated state and interface outputs.
    next_state = s;
    irq        = (p_irq != 0);
    prdata     = p_prdata;
    pready     = (p_pready != 0);
    pslverr    = (p_pslverr != 0);
  end

  // Commit the next state on the clock edge and apply the interface reset.
  always_ff @(posedge pclk or negedge presetn) begin : p_registers
    if (presetn == 1'b0) q <= reset_state();
    else q <= next_state;
  end
endmodule
