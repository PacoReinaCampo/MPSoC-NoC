////////////////////////////////////////////////////////////////////////////////
//                                            __ _      _     _               //
//                                           / _(_)    | |   | |              //
//                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              //
//               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              //
//              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              //
//               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              //
//                  | |                                                       //
//                  |_|                                                       //
//                                                                            //
//                                                                            //
//              Peripheral-NoC for MPSoC                                      //
//              Network on Chip for MPSoC                                     //
//              AMBA4 AXI4 Bus Interface                                      //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2018-2026 by the author(s)
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
//
////////////////////////////////////////////////////////////////////////////////
// Author(s):
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>

import peripheral_axi4_pkg::*;

// Bridge the AXI4 register interface to the per-tile transmit and receive endpoints.
module peripheral_noc_axi4 #(
  // Choose the number of mesh axes and their extents.
  parameter int          DIMENSIONS      = 2,
  parameter int          MESH_X          = 2,
  parameter int          MESH_Y          = 2,
  parameter int          MESH_Z          = 1,
  parameter int          MESH_T          = 1,
  parameter int          CHANNELS        = 1,
  parameter int          BUFFER_SIZE_IN  = 4,
  parameter int          BUFFER_SIZE_OUT = 4,
  parameter int          ID_WIDTH        = 4,
  parameter logic [31:0] BASE_ADDR       = 32'h0000_0000
) (
  // Clock and reset for this interface.
  input logic aclk,
  input logic aresetn,

  // Active-high level interrupt from any enabled receive mailbox
  output logic irq,

  // AXI4 Write Address Channel (AW)
  input  logic [ID_WIDTH-1:0] awid,
  input  logic [        31:0] awaddr,
  input  logic [         7:0] awlen,
  input  logic [         2:0] awsize,
  input  logic [         1:0] awburst,
  input  logic                awlock,
  input  logic [         3:0] awcache,
  input  logic [         2:0] awprot,
  input  logic [         3:0] awqos,
  input  logic [         3:0] awregion,
  input  logic                awvalid,
  output logic                awready,

  // AXI4 Write Data Channel (W)
  input  logic [31:0] wdata,
  input  logic [ 3:0] wstrb,
  input  logic        wlast,
  input  logic        wvalid,
  output logic        wready,

  // AXI4 Write Response Channel (B)
  output logic [ID_WIDTH-1:0] bid,
  output logic [         1:0] bresp,
  output logic                bvalid,
  input  logic                bready,

  // AXI4 Read Address Channel (AR)
  input  logic [ID_WIDTH-1:0] arid,
  input  logic [        31:0] araddr,
  input  logic [         7:0] arlen,
  input  logic [         2:0] arsize,
  input  logic [         1:0] arburst,
  input  logic                arlock,
  input  logic [         3:0] arcache,
  input  logic [         2:0] arprot,
  input  logic [         3:0] arqos,
  input  logic [         3:0] arregion,
  input  logic                arvalid,
  output logic                arready,

  // AXI4 Read Data Channel (R)
  output logic [ID_WIDTH-1:0] rid,
  output logic [        31:0] rdata,
  output logic [         1:0] rresp,
  output logic                rlast,
  output logic                rvalid,
  input  logic                rready
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  // Flit width and derived mesh geometry for the register interface.
  localparam int FLIT_WIDTH = 32;
  localparam int EFF_Z = (DIMENSIONS >= 3) ? MESH_Z : 1;
  localparam int EFF_T = (DIMENSIONS == 4) ? MESH_T : 1;
  localparam int NODES = MESH_X * MESH_Y * EFF_Z * EFF_T;
  localparam int TILE_STRIDE = 32;
  localparam int WINDOW_SIZE = NODES * TILE_STRIDE;

  // Per-tile 32-byte register map (word offsets 0..7)
  localparam logic [2:0] REG_TX_DATA = 3'd0;  // 0x00 R/W: staged 32-bit payload
  localparam logic [2:0] REG_TX_DEST = 3'd1;  // 0x04 R/W: destination tile ID
  localparam logic [2:0] REG_COMMAND = 3'd2;  // 0x08 W  : bit 0 injects packet
  localparam logic [2:0] REG_RX_DATA = 3'd3;  // 0x0C R  : consumes receive mailbox
  localparam logic [2:0] REG_RX_SOURCE = 3'd4;  // 0x10 R  : source tile of arrival
  localparam logic [2:0] REG_STATUS = 3'd5;  // 0x14 R  : bit 0 TX ready, bit 1 RX valid
  localparam logic [2:0] REG_IRQ_ENABLE = 3'd6;  // 0x18 R/W: bit 0 enables RX interrupt
  localparam logic [2:0] REG_NODE_INFO = 3'd7;  // 0x1C R  : tile, X, Y, Z, T geometry

  // Endpoint TX FSM states (2-flit wormhole packet: header + payload)
  localparam logic [1:0] STATE_TX_IDLE = 2'd0;
  localparam logic [1:0] STATE_TX_HEADER = 2'd1;
  localparam logic [1:0] STATE_TX_PAYLOAD = 2'd2;

  // Endpoint RX FSM states
  localparam logic STATE_RX_WAIT_HDR = 1'b0;
  localparam logic STATE_RX_WAIT_DATA = 1'b1;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  // Tile and channel indices for the local port wiring.
  genvar g;
  genvar c;

  // Reset distributed to the mesh and router logic.
  logic noc_rst;

  // Core NoC mesh local port interfaces
  logic [NODES-1:0][CHANNELS-1:0][FLIT_WIDTH-1:0] mesh_in_flit;
  logic [NODES-1:0][CHANNELS-1:0]                 mesh_in_last;
  logic [NODES-1:0][CHANNELS-1:0]                 mesh_in_valid;
  logic [NODES-1:0][CHANNELS-1:0]                 mesh_in_ready;

  // Return traffic from the mesh to the tile mailboxes.
  logic [NODES-1:0][CHANNELS-1:0][FLIT_WIDTH-1:0] mesh_out_flit;
  logic [NODES-1:0][CHANNELS-1:0]                 mesh_out_last;
  logic [NODES-1:0][CHANNELS-1:0]                 mesh_out_valid;
  logic [NODES-1:0][CHANNELS-1:0]                 mesh_out_ready;

  // Per-tile endpoint registers
  logic [NODES-1:0][31:0] tx_data_q;
  logic [NODES-1:0][ 7:0] tx_dest_q;
  logic [NODES-1:0][31:0] tx_pkt_data_q;
  logic [NODES-1:0][ 7:0] tx_pkt_dest_q;
  logic [NODES-1:0][ 1:0] tx_state_q;

  // Track the expected flit and retain received source and data.
  logic [NODES-1:0]       rx_state_q;
  logic [NODES-1:0][ 7:0] rx_hdr_src_q;
  logic [NODES-1:0]       rx_valid_q;
  logic [NODES-1:0][ 7:0] rx_source_q;
  logic [NODES-1:0][31:0] rx_data_q;

  // Per-tile interrupt masks and pending indications.
  logic [NODES-1:0] irq_enable_q;
  logic [NODES-1:0] tile_irq;

  // AXI4 Write Address burst tracker
  logic                aw_active_q;
  logic [        31:0] aw_addr_q;
  logic [         8:0] aw_count_q;
  logic [         8:0] aw_left_q;
  logic [         2:0] aw_size_q;
  logic [         1:0] aw_burst_q;
  logic [ID_WIDTH-1:0] aw_id_q;
  logic [         1:0] aw_resp_q;
  logic                aw_bad_q;

  // AXI4 Write Data single-beat buffer (allows W before/with/after AW)
  logic        w_valid_q;
  logic [31:0] w_data_q;
  logic [ 3:0] w_strb_q;
  logic        w_last_q;

  // AXI4 Write Response buffer
  logic                b_valid_q;
  logic [ID_WIDTH-1:0] b_id_q;
  logic [         1:0] b_resp_q;

  // AXI4 Read Address burst tracker
  logic                ar_active_q;
  logic [        31:0] ar_addr_q;
  logic [         8:0] ar_count_q;
  logic [         8:0] ar_left_q;
  logic [         2:0] ar_size_q;
  logic [         1:0] ar_burst_q;
  logic [ID_WIDTH-1:0] ar_id_q;
  logic                ar_bad_q;

  // AXI4 Read Data response buffer
  logic                r_valid_q;
  logic [ID_WIDTH-1:0] r_id_q;
  logic [        31:0] r_data_q;
  logic [         1:0] r_resp_q;
  logic                r_last_q;

  // Combinational write-beat & read-beat decode
  logic        wr_fire;
  logic        rd_fire;
  logic [31:0] wr_delta;
  logic        wr_in_window;
  logic [ 4:0] wr_tile;
  logic [ 2:0] wr_reg;
  logic [ 3:0] wr_lanes;
  logic [31:0] wr_bmask;
  logic [31:0] wr_cur_val;
  logic [31:0] wr_new_val;
  logic        wr_exp_last;
  logic [ 1:0] wr_beat_resp;
  logic [ 1:0] wr_accum_resp;
  logic        wr_commit;

  // Decode the read beat and track which successful reads consume a receive mailbox.
  logic [31:0] rd_delta;
  logic        rd_in_window;
  logic [ 4:0] rd_tile;
  logic [ 2:0] rd_reg;
  logic [ 3:0] rd_lanes;
  logic [31:0] rd_bmask;
  logic [31:0] rd_cur_val;
  logic [31:0] rd_beat_data;
  logic [ 1:0] rd_beat_resp;
  logic        rd_consume_rx;

  //////////////////////////////////////////////////////////////////////////////
  // Functions
  //////////////////////////////////////////////////////////////////////////////

  // Decode the byte lanes selected by transfer size and address.
  function automatic logic [3:0] axi_lanes(input logic [1:0] addr_lo,  // Byte offset within the word.
                                           input logic [2:0] size);
    case (size)
      AXI_BURST_SIZE_BYTE: begin
        axi_lanes = 4'b0001 << addr_lo;
      end
      AXI_BURST_SIZE_HALF: begin
        axi_lanes = addr_lo[0] ? 4'b0000 : (addr_lo[1] ? 4'b1100 : 4'b0011);
      end
      AXI_BURST_SIZE_WORD: begin
        axi_lanes = (addr_lo == 2'b00) ? 4'b1111 : 4'b0000;
      end
      default: begin
        axi_lanes = 4'b0000;
      end
    endcase
  endfunction

  // Replicate each byte strobe across its eight data bits.
  function automatic logic [31:0] expand_mask(
  // One strobe per byte lane.
                                              input logic [3:0] m);
    expand_mask = {{8{m[3]}}, {8{m[2]}}, {8{m[1]}}, {8{m[0]}}};
  endfunction

  // Check whether the requested burst satisfies the target restrictions.
  function automatic logic axi_burst_ok(input logic [31:0] addr,  // Address of the transfer.
                                        input logic [8:0] count,  // Number of beats in the burst.
                                        input logic [2:0] size,  // Size code in powers of two bytes.
                                        input logic [1:0] burst,  // Burst address mode.
                                        input logic lock_bit);
    // Address increment in bytes for this burst.
    logic [12:0] step;
    logic [12:0] low_off;
    logic [12:0] span;

    if ((axi_lanes(addr[1:0], size) == 4'b0000) || lock_bit || (burst == AXI_BURST_TYPE_RSRV)) begin
      axi_burst_ok = 1'b0;
    end else begin
      step    = 13'd1 << size;
      low_off = {1'b0, addr[11:0]};
      span    = {4'd0, count} << size;
      if (burst == AXI_BURST_TYPE_FIXED) begin
        axi_burst_ok = (count <= 9'd16) && ((low_off + step) <= 13'd4096);
      end else if (burst == AXI_BURST_TYPE_INCR) begin
        axi_burst_ok = ((low_off + span) <= 13'd4096);
      end else begin
        // AXI_BURST_TYPE_WRAP: length must be 2, 4, 8, or 16
        axi_burst_ok = (count == 9'd2) || (count == 9'd4) || (count == 9'd8) || (count == 9'd16);
      end
    end
  endfunction

  // Compute the next beat address for the requested burst type.
  function automatic logic [31:0] axi_burst_next(input logic [31:0] addr,  // Address of the transfer.
                                                 input logic [8:0] count,  // Number of beats in the burst.
                                                 input logic [2:0] size,  // Size code in powers of two bytes.
                                                 input logic [1:0] burst);
    // Address increment in bytes for this burst.
    logic [31:0] step;
    logic [31:0] span;
    logic [31:0] wrap_mask;

    if ((burst == AXI_BURST_TYPE_FIXED) || (size > AXI_BURST_SIZE_WORD)) begin
      axi_burst_next = addr;
    end else begin
      step = 32'd1 << size;
      span = {23'd0, count} << size;
      if ((burst == AXI_BURST_TYPE_WRAP) && (span > 32'd0)) begin
        wrap_mask = span - 32'd1;
        if ((addr & wrap_mask) == (span - step)) begin
          axi_burst_next = addr - (span - step);
        end else begin
          axi_burst_next = addr + step;
        end
      end else begin
        axi_burst_next = addr + step;
      end
    end
  endfunction

  // Select the addressed tile register and compose its read value.
  function automatic logic [31:0] read_tile_reg(input logic [4:0] tile_id,  // Index of the addressed tile.
                                                input logic [2:0] reg_id);
    // Geometry fields packed into the node information register.
    logic [3:0] z_info;
    logic [3:0] t_info;
    logic [7:0] x_info;
    logic [7:0] y_info;

    z_info = (DIMENSIONS >= 3) ? EFF_Z[3:0] : 4'd0;
    t_info = (DIMENSIONS == 4) ? EFF_T[3:0] : 4'd0;
    x_info = MESH_X[7:0];
    y_info = MESH_Y[7:0];

    if (int'(tile_id) < NODES) begin
      case (reg_id)
        REG_TX_DATA:    read_tile_reg = tx_data_q[tile_id];
        REG_TX_DEST:    read_tile_reg = {24'd0, tx_dest_q[tile_id]};
        REG_RX_DATA:    read_tile_reg = rx_valid_q[tile_id] ? rx_data_q[tile_id] : 32'd0;
        REG_RX_SOURCE:  read_tile_reg = {24'd0, rx_source_q[tile_id]};
        REG_STATUS:     read_tile_reg = {30'd0, rx_valid_q[tile_id], (tx_state_q[tile_id] == STATE_TX_IDLE)};
        REG_IRQ_ENABLE: read_tile_reg = {31'd0, irq_enable_q[tile_id]};
        REG_NODE_INFO:  read_tile_reg = {t_info, z_info, y_info, x_info, 3'd0, tile_id};
        default:        read_tile_reg = 32'd0;
      endcase
    end else begin
      read_tile_reg = 32'd0;
    end
  endfunction

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // Parameter sanity checks
  initial begin : p_check_parameters
    if (DIMENSIONS < 2 || DIMENSIONS > 4) begin
      $fatal(1, "peripheral_noc_axi4: DIMENSIONS must be 2, 3, or 4");
    end
    if (MESH_X < 1 || MESH_Y < 1 || EFF_Z < 1 || EFF_T < 1 || NODES > 32) begin
      $fatal(1, "peripheral_noc_axi4: total NODES must be between 1 and 32");
    end
    if (ID_WIDTH < 1 || ID_WIDTH > 16) begin
      $fatal(1, "peripheral_noc_axi4: ID_WIDTH must be between 1 and 16");
    end
    if (BASE_ADDR[1:0] != 2'b00) begin
      $fatal(1, "peripheral_noc_axi4: BASE_ADDR must be word aligned");
    end
  end

  // Core NoC uses active-high synchronous reset
  assign noc_rst = ~aresetn;

  // Generalized 2D / 3D / 4D NoC topology instantiation
  generate
    // Instantiate the 2D topology when selected by the dimension count.
    if (DIMENSIONS == 2) begin : gen_mesh2d
      // Route local tile traffic through the selected mesh geometry.
      peripheral_noc_mesh2d #(
        .FLIT_WIDTH      (FLIT_WIDTH),
        .CHANNELS        (CHANNELS),
        .ENABLE_VCHANNELS(1'b1),
        .X               (MESH_X),
        .Y               (MESH_Y),
        .BUFFER_SIZE_IN  (BUFFER_SIZE_IN),
        .BUFFER_SIZE_OUT (BUFFER_SIZE_OUT),
        .NODES           (NODES)
      ) u_noc_mesh2d (
        .clk      (aclk),
        .rst      (noc_rst),
        .in_flit  (mesh_in_flit),
        .in_last  (mesh_in_last),
        .in_valid (mesh_in_valid),
        .in_ready (mesh_in_ready),
        .out_flit (mesh_out_flit),
        .out_last (mesh_out_last),
        .out_valid(mesh_out_valid),
        .out_ready(mesh_out_ready)
      );
    end else
      if (DIMENSIONS == 3) begin : gen_mesh3d  // Instantiate the 3D topology when selected by the dimension count.
      // Route local tile traffic through the selected mesh geometry.
      peripheral_noc_mesh3d #(
        .FLIT_WIDTH      (FLIT_WIDTH),
        .CHANNELS        (CHANNELS),
        .ENABLE_VCHANNELS(1'b1),
        .X               (MESH_X),
        .Y               (MESH_Y),
        .Z               (EFF_Z),
        .BUFFER_SIZE_IN  (BUFFER_SIZE_IN),
        .BUFFER_SIZE_OUT (BUFFER_SIZE_OUT),
        .NODES           (NODES)
      ) u_noc_mesh3d (
        .clk      (aclk),
        .rst      (noc_rst),
        .in_flit  (mesh_in_flit),
        .in_last  (mesh_in_last),
        .in_valid (mesh_in_valid),
        .in_ready (mesh_in_ready),
        .out_flit (mesh_out_flit),
        .out_last (mesh_out_last),
        .out_valid(mesh_out_valid),
        .out_ready(mesh_out_ready)
      );
    end else begin : gen_mesh4d  // Instantiate the 4D topology when selected by the dimension count.
      // Route local tile traffic through the selected mesh geometry.
      peripheral_noc_mesh4d #(
        .FLIT_WIDTH      (FLIT_WIDTH),
        .CHANNELS        (CHANNELS),
        .ENABLE_VCHANNELS(1'b1),
        .T               (EFF_T),
        .X               (MESH_X),
        .Y               (MESH_Y),
        .Z               (EFF_Z),
        .BUFFER_SIZE_IN  (BUFFER_SIZE_IN),
        .BUFFER_SIZE_OUT (BUFFER_SIZE_OUT),
        .NODES           (NODES)
      ) u_noc_mesh4d (
        .clk      (aclk),
        .rst      (noc_rst),
        .in_flit  (mesh_in_flit),
        .in_last  (mesh_in_last),
        .in_valid (mesh_in_valid),
        .in_ready (mesh_in_ready),
        .out_flit (mesh_out_flit),
        .out_last (mesh_out_last),
        .out_valid(mesh_out_valid),
        .out_ready(mesh_out_ready)
      );
    end

    // Per-tile NoC local port wiring and interrupt aggregation
    for (g = 0; g < NODES; g = g + 1) begin : gen_tile_io
      // Encode the source tile in the packet header.
      localparam logic [7:0] TILE_ID_U8 = g[7:0];

      assign mesh_in_valid[g][0] = (tx_state_q[g] == STATE_TX_HEADER) || (tx_state_q[g] == STATE_TX_PAYLOAD);
      assign mesh_in_last[g][0] = (tx_state_q[g] == STATE_TX_PAYLOAD);
      assign mesh_in_flit[g][0] = (tx_state_q[g] == STATE_TX_HEADER) ?
        {tx_pkt_dest_q[g][4:0], 11'd0, tx_pkt_dest_q[g], TILE_ID_U8} : tx_pkt_data_q[g];
      assign mesh_out_ready[g][0] = ~rx_valid_q[g];

      // Tie off channels that carry no tile traffic.
      for (c = 1; c < CHANNELS; c = c + 1) begin : gen_unused_vc
        assign mesh_in_valid[g][c]  = 1'b0;
        assign mesh_in_last[g][c]   = 1'b0;
        assign mesh_in_flit[g][c]   = {FLIT_WIDTH{1'b0}};
        assign mesh_out_ready[g][c] = 1'b0;
      end

      assign tile_irq[g] = irq_enable_q[g] & rx_valid_q[g];
    end
  endgenerate

  assign irq = |tile_irq;

  // Strictly registered AXI4 handshake outputs (no combinational VALID->READY or READY->VALID paths)
  assign awready = aresetn && !aw_active_q && !b_valid_q;
  assign wready  = aresetn && !w_valid_q && !b_valid_q;
  assign arready = aresetn && !ar_active_q && !r_valid_q;

  assign bvalid = b_valid_q;
  assign bid    = b_id_q;
  assign bresp  = b_resp_q;

  assign rvalid = r_valid_q;
  assign rid    = r_id_q;
  assign rdata  = r_data_q;
  assign rresp  = r_resp_q;
  assign rlast  = r_last_q;

  // Combinational register access evaluation for active write beat or read beat
  always_comb begin : p_decode_access
    // Write beat decode (writes have priority over reads on the internal register port)
    wr_fire      = aw_active_q && w_valid_q;
    wr_exp_last  = (aw_left_q == 9'd1);
    wr_delta     = aw_addr_q - BASE_ADDR;
    wr_in_window = (wr_delta < WINDOW_SIZE[31:0]);
    wr_tile      = wr_delta[9:5];
    wr_reg       = wr_delta[4:2];
    wr_lanes     = axi_lanes(aw_addr_q[1:0], aw_size_q);
    wr_bmask     = expand_mask(w_strb_q);
    wr_cur_val   = wr_in_window ? read_tile_reg(wr_tile, wr_reg) : 32'd0;
    wr_new_val   = (wr_cur_val & ~wr_bmask) | (w_data_q & wr_bmask);
    wr_beat_resp = AXI_RESPONSE_OKAY;
    wr_commit    = 1'b0;

    if ((w_last_q != wr_exp_last) || ((w_strb_q & ~wr_lanes) != 4'b0000) || aw_bad_q) begin
      wr_beat_resp = AXI_RESPONSE_SLAVE_ERROR;
    end else if (!wr_in_window) begin
      wr_beat_resp = AXI_RESPONSE_DECODE_ERROR;
    end else if (w_strb_q != 4'b0000) begin
      case (wr_reg)
        REG_TX_DATA: begin
          wr_commit = 1'b1;
        end
        REG_TX_DEST: begin
          if (wr_new_val >= NODES[31:0]) begin
            wr_beat_resp = AXI_RESPONSE_SLAVE_ERROR;
          end else begin
            wr_commit = 1'b1;
          end
        end
        REG_COMMAND: begin
          if (wr_new_val[0] && (tx_state_q[wr_tile] != STATE_TX_IDLE)) begin
            wr_beat_resp = AXI_RESPONSE_SLAVE_ERROR;
          end else begin
            wr_commit = 1'b1;
          end
        end
        REG_IRQ_ENABLE: begin
          wr_commit = 1'b1;
        end
        default: begin
          wr_beat_resp = AXI_RESPONSE_SLAVE_ERROR;
        end
      endcase
    end

    // Accumulate worst error across burst beats (DECERR > SLVERR > OKAY)
    wr_accum_resp = (wr_beat_resp > aw_resp_q) ? wr_beat_resp : aw_resp_q;

    // Read beat decode (executes when no write beat is active and R channel buffer is free)
    rd_fire       = !wr_fire && ar_active_q && !r_valid_q;
    rd_delta      = ar_addr_q - BASE_ADDR;
    rd_in_window  = (rd_delta < WINDOW_SIZE[31:0]);
    rd_tile       = rd_delta[9:5];
    rd_reg        = rd_delta[4:2];
    rd_lanes      = axi_lanes(ar_addr_q[1:0], ar_size_q);
    rd_bmask      = expand_mask(rd_lanes);
    rd_cur_val    = rd_in_window ? read_tile_reg(rd_tile, rd_reg) : 32'd0;
    rd_beat_data  = 32'd0;
    rd_beat_resp  = AXI_RESPONSE_OKAY;
    rd_consume_rx = 1'b0;

    if (ar_bad_q || (rd_lanes == 4'b0000)) begin
      rd_beat_resp = AXI_RESPONSE_SLAVE_ERROR;
    end else if (!rd_in_window) begin
      rd_beat_resp = AXI_RESPONSE_DECODE_ERROR;
    end else begin
      rd_beat_data  = rd_cur_val & rd_bmask;
      rd_consume_rx = (rd_reg == REG_RX_DATA);
    end
  end

  // Sequential state update (AXI4 5-channel state + per-tile TX/RX endpoints)
  always_ff @(posedge aclk or negedge aresetn) begin : p_bus_and_tile_registers
    if (!aresetn) begin
      aw_active_q <= 1'b0;
      aw_addr_q   <= 32'd0;
      aw_count_q  <= 9'd0;
      aw_left_q   <= 9'd0;
      aw_size_q   <= AXI_BURST_SIZE_WORD;
      aw_burst_q  <= AXI_BURST_TYPE_INCR;
      aw_id_q     <= '0;
      aw_resp_q   <= AXI_RESPONSE_OKAY;
      aw_bad_q    <= 1'b0;

      w_valid_q <= 1'b0;
      w_data_q  <= 32'd0;
      w_strb_q  <= 4'd0;
      w_last_q  <= 1'b0;

      b_valid_q <= 1'b0;
      b_id_q    <= '0;
      b_resp_q  <= AXI_RESPONSE_OKAY;

      ar_active_q <= 1'b0;
      ar_addr_q   <= 32'd0;
      ar_count_q  <= 9'd0;
      ar_left_q   <= 9'd0;
      ar_size_q   <= AXI_BURST_SIZE_WORD;
      ar_burst_q  <= AXI_BURST_TYPE_INCR;
      ar_id_q     <= '0;
      ar_bad_q    <= 1'b0;

      r_valid_q <= 1'b0;
      r_id_q    <= '0;
      r_data_q  <= 32'd0;
      r_resp_q  <= AXI_RESPONSE_OKAY;
      r_last_q  <= 1'b0;

      for (int i = 0; i < NODES; i = i + 1) begin
        tx_data_q[i]     <= 32'd0;
        tx_dest_q[i]     <= 8'd0;
        tx_pkt_data_q[i] <= 32'd0;
        tx_pkt_dest_q[i] <= 8'd0;
        tx_state_q[i]    <= STATE_TX_IDLE;

        rx_state_q[i]   <= STATE_RX_WAIT_HDR;
        rx_hdr_src_q[i] <= 8'd0;
        rx_valid_q[i]   <= 1'b0;
        rx_source_q[i]  <= 8'd0;
        rx_data_q[i]    <= 32'd0;

        irq_enable_q[i] <= 1'b0;
      end
    end else begin
      // 1. Advance per-tile TX and RX endpoint FSMs on NoC handshakes
      for (int i = 0; i < NODES; i = i + 1) begin
        if (mesh_in_valid[i][0] && mesh_in_ready[i][0]) begin
          if (tx_state_q[i] == STATE_TX_HEADER) begin
            tx_state_q[i] <= STATE_TX_PAYLOAD;
          end else if (tx_state_q[i] == STATE_TX_PAYLOAD) begin
            tx_state_q[i] <= STATE_TX_IDLE;
          end
        end

        if (mesh_out_valid[i][0] && mesh_out_ready[i][0]) begin
          if (rx_state_q[i] == STATE_RX_WAIT_HDR) begin
            rx_hdr_src_q[i] <= mesh_out_flit[i][0][7:0];
            if (mesh_out_last[i][0]) begin
              rx_source_q[i] <= mesh_out_flit[i][0][7:0];
              rx_data_q[i]   <= mesh_out_flit[i][0];
              rx_valid_q[i]  <= 1'b1;
            end else begin
              rx_state_q[i] <= STATE_RX_WAIT_DATA;
            end
          end else begin
            rx_source_q[i] <= rx_hdr_src_q[i];
            rx_data_q[i]   <= mesh_out_flit[i][0];
            rx_valid_q[i]  <= 1'b1;
            rx_state_q[i]  <= STATE_RX_WAIT_HDR;
          end
        end
      end

      // 2. Complete B and R channel handshakes
      if (b_valid_q && bready) begin
        b_valid_q <= 1'b0;
      end
      if (r_valid_q && rready) begin
        r_valid_q <= 1'b0;
      end

      // 3. Service active write beat or read beat
      if (wr_fire) begin
        if (wr_commit) begin
          case (wr_reg)
            REG_TX_DATA: begin
              tx_data_q[wr_tile] <= wr_new_val;
            end
            REG_TX_DEST: begin
              tx_dest_q[wr_tile] <= wr_new_val[7:0];
            end
            REG_COMMAND: begin
              if (wr_new_val[0]) begin
                tx_pkt_dest_q[wr_tile] <= tx_dest_q[wr_tile];
                tx_pkt_data_q[wr_tile] <= tx_data_q[wr_tile];
                tx_state_q[wr_tile]    <= STATE_TX_HEADER;
              end
            end
            REG_IRQ_ENABLE: begin
              irq_enable_q[wr_tile] <= wr_new_val[0];
            end
            default: begin
            end
          endcase
        end

        w_valid_q <= 1'b0;
        aw_resp_q <= wr_accum_resp;
        aw_left_q <= aw_left_q - 9'd1;

        if (wr_exp_last || w_last_q) begin
          aw_active_q <= 1'b0;
          b_valid_q   <= 1'b1;
          b_id_q      <= aw_id_q;
          b_resp_q    <= wr_accum_resp;
        end else begin
          aw_addr_q <= axi_burst_next(aw_addr_q, aw_count_q, aw_size_q, aw_burst_q);
        end
      end else if (rd_fire) begin
        if (rd_consume_rx) begin
          rx_valid_q[rd_tile] <= 1'b0;
        end

        r_valid_q <= 1'b1;
        r_id_q    <= ar_id_q;
        r_data_q  <= rd_beat_data;
        r_resp_q  <= rd_beat_resp;
        r_last_q  <= (ar_left_q == 9'd1);
        ar_left_q <= ar_left_q - 9'd1;

        if (ar_left_q == 9'd1) begin
          ar_active_q <= 1'b0;
        end else begin
          ar_addr_q <= axi_burst_next(ar_addr_q, ar_count_q, ar_size_q, ar_burst_q);
        end
      end

      // 4. Accept independent AW, W, and AR channel handshakes
      if (awvalid && awready) begin
        aw_active_q <= 1'b1;
        aw_addr_q   <= awaddr;
        aw_count_q  <= {1'b0, awlen} + 9'd1;
        aw_left_q   <= {1'b0, awlen} + 9'd1;
        aw_size_q   <= awsize;
        aw_burst_q  <= awburst;
        aw_id_q     <= awid;
        if (axi_burst_ok(awaddr, {1'b0, awlen} + 9'd1, awsize, awburst, awlock)) begin
          aw_bad_q  <= 1'b0;
          aw_resp_q <= AXI_RESPONSE_OKAY;
        end else begin
          aw_bad_q  <= 1'b1;
          aw_resp_q <= AXI_RESPONSE_SLAVE_ERROR;
        end
      end

      if (wvalid && wready) begin
        w_valid_q <= 1'b1;
        w_data_q  <= wdata;
        w_strb_q  <= wstrb;
        w_last_q  <= wlast;
      end

      if (arvalid && arready) begin
        ar_active_q <= 1'b1;
        ar_addr_q   <= araddr;
        ar_count_q  <= {1'b0, arlen} + 9'd1;
        ar_left_q   <= {1'b0, arlen} + 9'd1;
        ar_size_q   <= arsize;
        ar_burst_q  <= arburst;
        ar_id_q     <= arid;
        ar_bad_q    <= !axi_burst_ok(araddr, {1'b0, arlen} + 9'd1, arsize, arburst, arlock);
      end
    end
  end

endmodule
