// BackBone bus functional model with a ready/valid command interface.
// Submit one command at a time. REQ_ADDR is a byte address and REQ_SIZE is log2(bytes).
// Request and response data are right justified. The model selects the bus byte lanes.
// Hold REQ_VALID and its payload until REQ_READY. Hold the response until RESP_READY.
// Response codes: 0 = OK, 1 = invalid command or protocol response, 2 = target error,
// 3 = AXI decode error. The model waits for bus completion or an explicit reset.
// BackBone uses native 16-bit accesses and has no target error signal.
// Each command runs on the supplied protocol clock.

module peripheral_dbg_bb (
  // Clock and reset for this interface.
  input logic mclk,
  input logic puc_rst,

  // Host command and response channels.
  input  logic        req_valid,
  output logic        req_ready,
  input  logic        req_write,
  input  logic [31:0] req_addr,
  input  logic [ 1:0] req_size,
  input  logic [31:0] req_wdata,
  output logic        resp_valid,
  input  logic        resp_ready,
  output logic [ 1:0] resp_code,
  output logic [31:0] resp_rdata,

  // Bus master pins for the selected protocol.
  output logic [13:0] per_addr,
  output logic        per_en,
  output logic [ 1:0] per_we,
  output logic [15:0] per_din,
  input  logic [15:0] per_dout
);

  // Response codes distinguish success, protocol errors and target errors.
  localparam logic [1:0] OKAY = 2'd0;
  localparam logic [1:0] PROTOCOL = 2'd1;
  localparam logic [1:0] TARGET_ERROR = 2'd2;
  // Use a 32-bit word for data and address calculations.
  typedef logic [31:0] word_t;
  // Track the current bus transaction and its saved fields.
  typedef enum int {
    STATE_IDLE,
    STATE_RESPONSE,
    STATE_LOW_HALF,
    STATE_HIGH_HALF
  } state_t;
  // Current command phase and saved transfer information.
  state_t          state;
  // Latched request fields and response data for the outstanding transfer.
  logic   [32-1:0] address;
  logic   [ 2-1:0] size_code;
  logic   [32-1:0] payload;
  logic   [ 4-1:0] strobe;
  logic   [ 2-1:0] response_code;
  logic   [32-1:0] response_data;
  logic            write_request;
  logic   [16-1:0] low_data;

  // Translate the abstract transfer size and byte address to bus byte enables.
  function automatic logic [3:0] select_lanes(input logic [1:0] size,  // Size code in powers of two bytes.
                                              input word_t addr);
    case (size)
      0:       return 4'b0001 << addr[1:0];
      1:       return 4'b0011 << addr[1:0];
      2:       return 4'b1111;
      default: return 4'b0000;
    endcase
  endfunction

  // Mask off bytes beyond the requested transfer size.
  function automatic word_t data_mask(
  // Transfer size encoded as the logarithm of the byte count.
                                      input logic [1:0] size);
    case (size)
      0:       return 32'h000000FF;
      1:       return 32'h0000FFFF;
      default: return 32'hFFFFFFFF;
    endcase
  endfunction

  // Right-justify the addressed bytes for the host response.
  function automatic word_t unpack_data(input word_t data,  // Transfer payload.
                                        input word_t addr,  // Address of the transfer.
                                        input logic [1:0] size);
    return (data >> {addr[1:0], 3'b000}) & data_mask(size);
  endfunction

  // Check transfer size, alignment and write payload before issuing a bus request.
  function automatic logic valid_command(input word_t addr,  // Address of the transfer.
                                         input word_t data,  // Transfer payload.
                                         input logic [1:0] size,  // Size code in powers of two bytes.
                                         input logic wr);
    return size != 2'b11 && (size != 2'b01 || !addr[0]) && (size != 2'b10 || addr[1:0] == 2'b00) &&
      (!wr || (data & ~data_mask(size)) == 0);
  endfunction

  // Derive bus outputs from the latched command and the current handshake phase.
  always_comb begin : p_drive_bus
    req_ready  = '0;
    resp_valid = '0;
    resp_code  = '0;
    resp_rdata = '0;
    per_addr   = '0;
    per_en     = '0;
    per_we     = '0;
    per_din    = '0;

    if ((puc_rst == 1'd0)) begin
      case (state)
        STATE_IDLE: begin
          req_ready = 1'd1;
        end
        STATE_RESPONSE: begin
          resp_valid = 1'd1;
          resp_code  = response_code;
          resp_rdata = response_data;
        end
        STATE_LOW_HALF, STATE_HIGH_HALF: begin
          per_en = 1'd1;
          if ((state == STATE_LOW_HALF)) begin
            per_addr = {address[14:2], 1'b0};
            per_din  = payload[15:0];
            if ((write_request == 1'd1)) begin
              per_we = strobe[1:0];
            end
          end else begin
            per_addr = {address[14:2], 1'b1};
            per_din  = payload[31:16];
            if ((write_request == 1'd1)) begin
              per_we = strobe[3:2];
            end
          end
        end
      endcase
    end
  end

  // Latch an accepted command once and retain its response until consumed.
  always_ff @(posedge mclk) begin : p_command_registers
    if ((puc_rst == 1'd1)) begin
      state         <= STATE_IDLE;
      address       <= 32'd0;
      size_code     <= 2'd0;
      payload       <= 32'd0;
      strobe        <= 4'd0;
      response_code <= OKAY;
      response_data <= 32'd0;
      write_request <= 1'd0;
      low_data      <= 16'd0;
    end else begin
      case (state)
        STATE_IDLE: begin
          if ((req_valid == 1'd1)) begin
            if ((valid_command(req_addr, req_wdata, req_size, req_write) && (req_addr[31:15] == 17'd0))) begin
              address       <= req_addr;
              size_code     <= req_size;
              payload       <= req_wdata << {req_addr[1:0], 3'b000};
              strobe        <= select_lanes(req_size, req_addr);
              write_request <= req_write;
              low_data      <= 16'd0;
              if ((req_addr[1] == 1'd1)) begin
                state <= STATE_HIGH_HALF;
              end else begin
                state <= STATE_LOW_HALF;
              end
            end else begin
              response_code <= PROTOCOL;
              response_data <= '0;
              state         <= STATE_RESPONSE;
            end
          end
        end
        STATE_RESPONSE: begin
          if ((resp_ready == 1'd1)) begin
            state <= STATE_IDLE;
          end
        end
        STATE_LOW_HALF: begin
          // Split a 32-bit command into consecutive native halfword cycles.
          if ((strobe[3:2] != 2'd0)) begin
            low_data <= per_dout;
            state    <= STATE_HIGH_HALF;
          end else begin
            if ((write_request == 1'd1)) begin
              response_code <= OKAY;
              response_data <= '0;
              state         <= STATE_RESPONSE;
            end else begin
              response_code <= OKAY;
              response_data <= unpack_data({16'b0, per_dout}, address, size_code);
              state         <= STATE_RESPONSE;
            end
          end
        end
        STATE_HIGH_HALF: begin
          if ((write_request == 1'd1)) begin
            response_code <= OKAY;
            response_data <= '0;
            state         <= STATE_RESPONSE;
          end else begin
            response_code <= OKAY;
            response_data <= unpack_data({per_dout, low_data}, address, size_code);
            state         <= STATE_RESPONSE;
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
  // Configure the depth of the reference memory in words.
  parameter int          DEPTH_WORDS = 8,
  parameter logic [31:0] BASE_ADDR   = 32'h00000180
) (
  // Clock and reset for this interface.
  input logic mclk,
  input logic puc_rst,

  // BackBone bus interface.
  input  logic [13:0] per_addr,
  input  logic        per_en,
  input  logic [ 1:0] per_we,
  input  logic [15:0] per_din,
  output logic [15:0] per_dout
);
  // Size of the decoded address window in bytes.
  localparam int WINDOW_SIZE = DEPTH_WORDS * 4;

  // Response encodings used by the target transaction logic.
  localparam int RESP_OKAY = 0;
  localparam int RESP_SLVERR = 2;
  localparam int RESP_DECERR = 3;

  // Use a 32-bit word for data and address calculations.
  typedef logic [31:0] word_t;
  // Index the backing storage in words.
  typedef word_t ram_t[0:DEPTH_WORDS-1];
  // Track the current bus transaction and its saved fields.
  typedef struct packed {
    // One staged write. A bus adapter commits it only when the transfer completes.
    int write_index;
    int write_mask;
    word_t write_data;

  } state_t;

  // Return read data together with the response code.
  typedef struct packed {
    // Returned word and completion status for a bus access.
    word_t data;
    int err;
  } result_t;

  // The reference register bank is cleared by the bus clock during reset.
  ram_t ram;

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

  // Decode byte addresses inside the exact memory window, even for a non-power-of-two depth.
  // The base-address check prevents address-space wrap in the decoded window.
  function automatic int decode(
  // Byte address on the bus.
                                input word_t addr);
    // Offset from the configured base address.
    word_t delta;
    delta = addr - BASE_ADDR;
    if (delta >= word(WINDOW_SIZE)) return -1;
    return int'(delta >> 2);
  endfunction

  // Service one read or stage one byte-enabled write to the single memory port.
  // The bus adapter separately checks protocol-specific alignment and strobes.
  task automatic access_ram(inout state_t s,  // RAM transaction state.
                            const ref ram_t contents,  // Read-only reference to the backing RAM.
                            input word_t addr,  // Address of the transfer.
                            input int wr,  // Select a write instead of a read.
                            input word_t data,  // Transfer payload.
                            input int mask,  // One write or read enable per byte.
                            output result_t result);
    // Word index within the reference RAM.
    int index;
    result = '{data: '0, err: RESP_OKAY};
    index  = decode(addr);
    if (index < 0) result.err = RESP_DECERR;
    else if (wr == 0) result.data = contents[index] & byte_mask(mask);
    else begin
      s.write_index = index;
      s.write_mask  = mask;
      s.write_data  = data;
    end
  endtask

  function automatic state_t reset_state();
    return '0;
  endfunction

  // Validate the complete RAM window.
  initial begin : p_check_parameters
    a_base_alignment :
    assert (BASE_ADDR[1:0] == 2'b00)
    else $fatal(1, "BASE_ADDR must be word aligned");
    a_address_window :
    assert (33'(BASE_ADDR) + 33'(WINDOW_SIZE) <= 33'h100000000)
    else $fatal(1, "RAM window exceeds the address space");
    a_peripheral_range :
    assert (33'(BASE_ADDR) + 33'(WINDOW_SIZE) <= 33'd32768)
    else $fatal(1, "RAM window exceeds the BackBone address space");
  end

  // Commit only the selected lanes at the clock edge. Read data is captured
  // by the bus adapter where the protocol requires a buffered response.
  always_ff @(posedge mclk) begin : p_memory_write
    if (puc_rst == 1'b1) begin
      for (int index = 0; index < DEPTH_WORDS; index++) ram[index] <= '0;
    end else begin
      for (int lane = 0; lane < 4; lane++) begin
        if (has(next_state.write_mask, lane))
          ram[next_state.write_index][8*lane+:8] <= next_state.write_data[8*lane+:8];
      end
    end
  end

  // Drive bus outputs and compute the next state from the current clock cycle.
  always_comb begin : p_next_logic
    state_t  s;
    result_t res;
    word_t   addr;
    int      high;
    int      p_puc_rst;
    int      p_per_addr;
    int      p_per_en;
    int      p_per_we;
    int      p_per_din;
    int      p_per_dout;

    p_puc_rst    = int'(puc_rst);
    p_per_addr   = int'(per_addr);
    p_per_en     = int'(per_en);
    p_per_we     = int'(per_we);
    p_per_din    = int'(per_din);
    p_per_dout   = 0;
    s            = q;
    s.write_mask = 0;
    res.data     = word(0);
    res.err      = RESP_OKAY;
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
          access_ram(s, ram, addr, 1, shl(word(p_per_din), 16 * high), p_per_we * pow2(2 * high), res);
        end
      end
    end

    // Publish the updated state and interface outputs.
    next_state = s;
    per_dout   = p_per_dout[16-1:0];
  end

  // Commit the next state on the clock edge and apply the interface reset.
  always_ff @(posedge mclk or posedge puc_rst) begin : p_registers
    if (puc_rst == 1'b1) q <= reset_state();
    else q <= next_state;
  end
endmodule
