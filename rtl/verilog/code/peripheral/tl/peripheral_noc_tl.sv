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
//              TileLink TL-UL Bus Interface                                  //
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

import peripheral_tl_pkg::*;

// Bridge the TL register interface to the per-tile transmit and receive endpoints.
module peripheral_noc_tl #(
  // Choose the number of mesh axes and their extents.
  parameter int          DIMENSIONS      = 2,
  parameter int          MESH_X          = 2,
  parameter int          MESH_Y          = 2,
  parameter int          MESH_Z          = 1,
  parameter int          MESH_T          = 1,
  parameter int          CHANNELS        = 1,
  parameter int          BUFFER_SIZE_IN  = 4,
  parameter int          BUFFER_SIZE_OUT = 4,
  parameter int          SOURCE_WIDTH    = 4,
  parameter logic [31:0] BASE_ADDR       = 32'h0000_0000
) (
  // Clock and reset for this interface.
  input logic clk,
  input logic rst,

  // Active-high level interrupt from any enabled receive mailbox
  output logic irq,

  // TileLink 1.8 TL-UL Request Channel (A)
  input  logic                    a_valid,
  output logic                    a_ready,
  input  logic [             2:0] a_opcode,
  input  logic [             2:0] a_param,
  input  logic [             2:0] a_size,
  input  logic [SOURCE_WIDTH-1:0] a_source,
  input  logic [            31:0] a_address,
  input  logic [             3:0] a_mask,
  input  logic [            31:0] a_data,
  input  logic                    a_corrupt,

  // TileLink 1.8 TL-UL Response Channel (D)
  output logic                    d_valid,
  input  logic                    d_ready,
  output logic [             2:0] d_opcode,
  output logic [             1:0] d_param,
  output logic [             2:0] d_size,
  output logic [SOURCE_WIDTH-1:0] d_source,
  output logic                    d_sink,
  output logic                    d_denied,
  output logic [            31:0] d_data,
  output logic                    d_corrupt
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

  // TileLink Channel D registered response buffer
  logic                    d_valid_q;
  logic [             2:0] d_opcode_q;
  logic [             2:0] d_size_q;
  logic [SOURCE_WIDTH-1:0] d_source_q;
  logic                    d_denied_q;
  logic [            31:0] d_data_q;
  logic                    d_corrupt_q;

  // Combinational Channel A decode & validation
  logic        a_fire;
  logic        a_is_get;
  logic        a_is_put_full;
  logic        a_is_put_part;
  logic [ 3:0] a_lanes;
  logic        a_proto_ok;
  logic [31:0] acc_delta;
  logic        acc_in_window;
  logic [ 4:0] acc_tile;
  logic [ 2:0] acc_reg;
  logic [ 3:0] acc_mask;
  logic [31:0] acc_bmask;
  logic [31:0] acc_cur_val;
  logic [31:0] acc_new_val;
  logic [31:0] acc_rdata;
  logic        acc_err;
  logic        acc_commit;

  //////////////////////////////////////////////////////////////////////////////
  // Functions
  //////////////////////////////////////////////////////////////////////////////

  // Decode the byte lanes selected by transfer size and address.
  function automatic logic [3:0] tl_lanes(input logic [1:0] addr_lo,  // Byte offset within the word.
                                          input logic [2:0] size);
    case (size)
      3'd0: begin
        tl_lanes = 4'b0001 << addr_lo;
      end
      3'd1: begin
        tl_lanes = addr_lo[0] ? 4'b0000 : (addr_lo[1] ? 4'b1100 : 4'b0011);
      end
      3'd2: begin
        tl_lanes = (addr_lo == 2'b00) ? 4'b1111 : 4'b0000;
      end
      default: begin
        tl_lanes = 4'b0000;
      end
    endcase
  endfunction

  // Replicate each byte strobe across its eight data bits.
  function automatic logic [31:0] expand_mask(
  // One strobe per byte lane.
                                              input logic [3:0] m);
    expand_mask = {{8{m[3]}}, {8{m[2]}}, {8{m[1]}}, {8{m[0]}}};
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
      $fatal(1, "peripheral_noc_tl: DIMENSIONS must be 2, 3, or 4");
    end
    if (MESH_X < 1 || MESH_Y < 1 || EFF_Z < 1 || EFF_T < 1 || NODES > 32) begin
      $fatal(1, "peripheral_noc_tl: total NODES must be between 1 and 32");
    end
    if (SOURCE_WIDTH < 1 || SOURCE_WIDTH > 16) begin
      $fatal(1, "peripheral_noc_tl: SOURCE_WIDTH must be between 1 and 16");
    end
    if (BASE_ADDR[1:0] != 2'b00) begin
      $fatal(1, "peripheral_noc_tl: BASE_ADDR must be word aligned");
    end
  end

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
        .clk      (clk),
        .rst      (rst),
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
        .clk      (clk),
        .rst      (rst),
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
        .clk      (clk),
        .rst      (rst),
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

  // Strictly registered TileLink 1.8 TL-UL handshake outputs (no combinational loops)
  assign a_ready   = !rst && !d_valid_q;
  assign d_valid   = d_valid_q;
  assign d_opcode  = d_opcode_q;
  assign d_param   = 2'd0;
  assign d_size    = d_size_q;
  assign d_source  = d_source_q;
  assign d_sink    = 1'b0;
  assign d_denied  = d_denied_q;
  assign d_data    = d_data_q;
  assign d_corrupt = d_corrupt_q;

  // Combinational Channel A protocol check & register access evaluation
  always_comb begin : p_decode_access
    a_fire        = a_valid && a_ready;
    a_is_get      = (a_opcode == OPCODE_TL_A_GET);
    a_is_put_full = (a_opcode == OPCODE_TL_A_PUT_FULL_DATA);
    a_is_put_part = (a_opcode == OPCODE_TL_A_PUT_PARTIAL_DATA);
    a_lanes       = tl_lanes(a_address[1:0], a_size);

    a_proto_ok = (a_lanes != 4'b0000) && (a_param == 3'd0) && !a_corrupt &&
      (((a_is_get || a_is_put_full) && (a_mask == a_lanes)) || (a_is_put_part && ((a_mask & ~a_lanes) == 4'b0000)));

    acc_delta     = a_address - BASE_ADDR;
    acc_in_window = (acc_delta < WINDOW_SIZE[31:0]);
    acc_tile      = acc_delta[9:5];
    acc_reg       = acc_delta[4:2];
    acc_mask      = a_is_get ? a_lanes : a_mask;
    acc_bmask     = expand_mask(acc_mask);
    acc_cur_val   = acc_in_window ? read_tile_reg(acc_tile, acc_reg) : 32'd0;
    acc_new_val   = (acc_cur_val & ~acc_bmask) | (a_data & acc_bmask);
    acc_rdata     = 32'd0;
    acc_err       = 1'b0;

    if (!a_proto_ok || !acc_in_window) begin
      acc_err = 1'b1;
    end else if (a_is_get) begin
      acc_rdata = acc_cur_val & acc_bmask;
    end else if (acc_mask != 4'b0000) begin
      case (acc_reg)
        REG_TX_DATA: begin
          acc_err = 1'b0;
        end
        REG_TX_DEST: begin
          if (acc_new_val >= NODES[31:0]) begin
            acc_err = 1'b1;
          end
        end
        REG_COMMAND: begin
          if (acc_new_val[0] && (tx_state_q[acc_tile] != STATE_TX_IDLE)) begin
            acc_err = 1'b1;
          end
        end
        REG_IRQ_ENABLE: begin
          acc_err = 1'b0;
        end
        default: begin
          acc_err = 1'b1;
        end
      endcase
    end

    acc_commit = a_fire && !acc_err;
  end

  // Sequential state update (TileLink A/D channels + per-tile TX/RX endpoints)
  always_ff @(posedge clk or posedge rst) begin : p_bus_and_tile_registers
    if (rst) begin
      d_valid_q   <= 1'b0;
      d_opcode_q  <= OPCODE_TL_D_ACCESS_ACK;
      d_size_q    <= 3'd0;
      d_source_q  <= '0;
      d_denied_q  <= 1'b0;
      d_data_q    <= 32'd0;
      d_corrupt_q <= 1'b0;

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

      // 2. Complete Channel D handshake
      if (d_valid_q && d_ready) begin
        d_valid_q <= 1'b0;
      end

      // 3. Accept Channel A request and enqueue Channel D response
      if (a_fire) begin
        d_valid_q   <= 1'b1;
        d_opcode_q  <= a_is_get ? OPCODE_TL_D_ACCESS_ACK_DATA : OPCODE_TL_D_ACCESS_ACK;
        d_size_q    <= a_size;
        d_source_q  <= a_source;
        d_denied_q  <= acc_err;
        d_data_q    <= acc_err ? 32'd0 : acc_rdata;
        // TileLink 1.8: AccessAckData with d_denied=1 must set d_corrupt=1; AccessAck sets d_corrupt=0
        d_corrupt_q <= acc_err && a_is_get;
      end

      // 4. Commit register side effects
      if (acc_commit) begin
        if (a_is_get) begin
          if (acc_reg == REG_RX_DATA) begin
            rx_valid_q[acc_tile] <= 1'b0;
          end
        end else if (acc_mask != 4'b0000) begin
          case (acc_reg)
            REG_TX_DATA: begin
              tx_data_q[acc_tile] <= acc_new_val;
            end
            REG_TX_DEST: begin
              tx_dest_q[acc_tile] <= acc_new_val[7:0];
            end
            REG_COMMAND: begin
              if (acc_new_val[0]) begin
                tx_pkt_dest_q[acc_tile] <= tx_dest_q[acc_tile];
                tx_pkt_data_q[acc_tile] <= tx_data_q[acc_tile];
                tx_state_q[acc_tile]    <= STATE_TX_HEADER;
              end
            end
            REG_IRQ_ENABLE: begin
              irq_enable_q[acc_tile] <= acc_new_val[0];
            end
            default: begin
            end
          endcase
        end
      end
    end
  end

endmodule
