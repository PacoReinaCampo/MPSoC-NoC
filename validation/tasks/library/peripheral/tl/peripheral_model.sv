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
//              MPSoC-NoC Verification Template                               //
//              Tasks PERIPHERAL Model Interface                              //
//              TileLink (TL-UL) Bus Interface                                //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2022-2026 by the author(s)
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

// Bundle TileLink requests and responses for the test environment.
interface peripheral_design_if #(
  // Bus width and target configuration.
  parameter int          SOURCE_WIDTH = 4,
  parameter logic [31:0] BASE_ADDR    = 32'h0000_0000
) (
  // Clock for the TileLink transfer interface.
  input logic clk
);
  // Tile register byte offsets.
  localparam logic [31:0] REG_TX_DATA = 32'h0000_0000;
  localparam logic [31:0] REG_TX_DEST = 32'h0000_0004;
  localparam logic [31:0] REG_COMMAND = 32'h0000_0008;
  localparam logic [31:0] REG_RX_DATA = 32'h0000_000C;
  localparam logic [31:0] REG_RX_SOURCE = 32'h0000_0010;
  localparam logic [31:0] REG_STATUS = 32'h0000_0014;
  localparam logic [31:0] REG_IRQ_ENABLE = 32'h0000_0018;
  localparam logic [31:0] REG_NODE_INFO = 32'h0000_001C;

  // Reset and channel handshake signals.
  logic                    rst;
  logic                    irq;
  logic                    a_valid;
  logic                    a_ready;
  logic [             2:0] a_opcode;
  logic [             2:0] a_param;
  logic [             2:0] a_size;
  logic [SOURCE_WIDTH-1:0] a_source;
  logic [            31:0] a_address;
  logic [             3:0] a_mask;
  logic [            31:0] a_data;
  logic                    a_corrupt;
  logic                    d_valid;
  logic                    d_ready;
  logic [             2:0] d_opcode;
  logic [             1:0] d_param;
  logic [             2:0] d_size;
  logic [SOURCE_WIDTH-1:0] d_source;
  logic                    d_sink;
  logic                    d_denied;
  logic [            31:0] d_data;
  logic                    d_corrupt;

  // Map a register offset into the selected 32-byte tile window.
  function automatic logic [31:0] tile_addr(input int tile,  // Tile index.
                                            input logic [31:0] reg_off);  // Byte offset within the tile.
    return BASE_ADDR + (tile * 32) + reg_off;
  endfunction

  // Encode mesh dimensions and tile identity for the discovery check.
  function automatic logic [31:0] exp_node_info(input int tile  /* Tile index. */);
    return {4'd0, 4'd0, 8'd2, 8'd2, tile[7:0]};
  endfunction

  // Initialize request lines and deassert reset after the startup interval.
  task automatic reset_bus;
    rst       = 1'b1;
    a_valid   = 1'b0;
    a_opcode  = OPCODE_TL_A_GET;
    a_param   = 3'd0;
    a_size    = 3'd2;
    a_source  = '0;
    a_address = 32'h0;
    a_mask    = 4'hF;
    a_data    = 32'h0;
    a_corrupt = 1'b0;
    d_ready   = 1'b0;
    repeat (2) @(negedge clk);
    if (irq !== 1'b0 || d_valid !== 1'b0) $fatal(1, "TL reset state failed (irq=%b d_valid=%b)", irq, d_valid);
    rst = 1'b0;
    @(negedge clk);
  endtask

  // Issue a bus write and observe the response.
  task automatic write_transfer(input logic [31:0] address,  // Transfer address.
                                input logic [31:0] data,  // Transfer payload.
                                input logic [3:0] mask = 4'hF,  // Active lane mask.
                                input logic [2:0] opcode = OPCODE_TL_A_PUT_FULL_DATA,  // TileLink request operation.
                                input logic [SOURCE_WIDTH-1:0] src_id = 4'h3,  // Request source identifier.
                                input bit exp_denied = 1'b0);  // Expected denial flag.
    @(negedge clk);
    a_valid   = 1'b1;
    a_opcode  = opcode;
    a_param   = 3'd0;
    a_size    = 3'd2;
    a_source  = src_id;
    a_address = address;
    a_mask    = mask;
    a_data    = data;
    a_corrupt = 1'b0;
    do @(posedge clk); while (!a_ready);
    @(negedge clk);
    a_valid = 1'b0;
    d_ready = 1'b1;
    do @(posedge clk); while (!d_valid);
    if (d_opcode !== OPCODE_TL_D_ACCESS_ACK || d_source !== src_id || d_size !== 3'd2 || d_denied !== exp_denied)
      $fatal(
        1, "TL put at %h failed (op=%0d src=%h denied=%b exp=%b)", address, d_opcode, d_source, d_denied, exp_denied
      );
    @(negedge clk);
    d_ready = 1'b0;
  endtask

  // Issue a bus read and sample the response.
  task automatic read_transfer(input logic [31:0] address,  // Transfer address.
                               output logic [31:0] rdata_out,  // Captured read data.
                               input logic [SOURCE_WIDTH-1:0] src_id = 4'h5,  // Request source identifier.
                               input bit exp_denied = 1'b0);  // Expected denial flag.
    @(negedge clk);
    a_valid   = 1'b1;
    a_opcode  = OPCODE_TL_A_GET;
    a_param   = 3'd0;
    a_size    = 3'd2;
    a_source  = src_id;
    a_address = address;
    a_mask    = 4'hF;
    a_data    = 32'h0;
    a_corrupt = 1'b0;
    do @(posedge clk); while (!a_ready);
    @(negedge clk);
    a_valid = 1'b0;
    d_ready = 1'b1;
    do @(posedge clk); while (!d_valid);
    if (d_opcode !== OPCODE_TL_D_ACCESS_ACK_DATA || d_source !== src_id || d_size !== 3'd2 || d_denied !== exp_denied)
      $fatal(
        1, "TL get at %h failed (op=%0d src=%h denied=%b exp=%b)", address, d_opcode, d_source, d_denied, exp_denied
      );
    if (exp_denied && d_corrupt !== 1'b1) $fatal(1, "TL denied AccessAckData must set d_corrupt=1");
    rdata_out = d_data;
    @(negedge clk);
    d_ready = 1'b0;
  endtask

  // Program a transfer and check receive data, source and status.
  task automatic send_and_verify_packet(input int src_tile,  // Transmitting tile.
                                        input int dst_tile,  // Receiving tile.
                                        input logic [31:0] payload,  // Transmit data word.
                                        input bit irq_first);  // Enable the interrupt before transmission.
    // Readback value used by the register checks.
    logic [31:0] rd;
    bit          arrived;
    if (irq_first) begin
      write_transfer(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0001);
      if (irq !== 1'b0) $fatal(1, "TL IRQ must be low before packet arrival");
    end
    write_transfer(tile_addr(src_tile, REG_TX_DATA), payload);
    write_transfer(tile_addr(src_tile, REG_TX_DEST), dst_tile[31:0]);
    write_transfer(tile_addr(src_tile, REG_COMMAND), 32'h0000_0001);
    arrived = 1'b0;
    for (int cyc = 0; cyc < 100; cyc++) begin
      @(posedge clk);
      if (irq_first && irq === 1'b1) begin
        arrived = 1'b1;
        break;
      end else if (!irq_first && cyc >= 24) begin
        read_transfer(tile_addr(dst_tile, REG_STATUS), rd);
        if (rd[1]) begin
          arrived = 1'b1;
          break;
        end
      end
    end
    if (!arrived) $fatal(1, "TL packet timeout %0d -> %0d", src_tile, dst_tile);
    if (!irq_first) begin
      if (irq !== 1'b0) $fatal(1, "TL IRQ asserted while masked");
      write_transfer(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0001);
      @(negedge clk);
      if (irq !== 1'b1) $fatal(1, "TL IRQ did not assert on unmask");
    end
    read_transfer(tile_addr(dst_tile, REG_STATUS), rd);
    if (rd[1] !== 1'b1) $fatal(1, "TL STATUS.rx_valid not set");
    read_transfer(tile_addr(dst_tile, REG_RX_SOURCE), rd);
    if (rd !== src_tile[31:0]) $fatal(1, "TL RX_SOURCE mismatch: got %0d exp %0d", rd, src_tile);
    if (irq !== 1'b1) $fatal(1, "TL IRQ cleared prematurely by RX_SOURCE read");
    read_transfer(tile_addr(dst_tile, REG_RX_DATA), rd);
    if (rd !== payload) $fatal(1, "TL RX_DATA mismatch: got %h exp %h", rd, payload);
    @(negedge clk);
    if (irq !== 1'b0) $fatal(1, "TL IRQ did not clear after RX_DATA pop");
    read_transfer(tile_addr(dst_tile, REG_STATUS), rd);
    if (rd[1] !== 1'b0) $fatal(1, "TL STATUS.rx_valid did not clear after pop");
    write_transfer(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0000);
  endtask

  // Reset the bus and exercise the directed access scenarios.
  task automatic run;
    // Readback value used by the register checks.
    logic [31:0] rd;
    reset_bus();
    read_transfer(tile_addr(0, REG_NODE_INFO), rd, 4'h1);
    if (rd !== exp_node_info(0)) $fatal(1, "TL NODE_INFO[0] mismatch: %h", rd);
    read_transfer(tile_addr(3, REG_NODE_INFO), rd, 4'h2);
    if (rd !== exp_node_info(3)) $fatal(1, "TL NODE_INFO[3] mismatch: %h", rd);

    // PutFullData and PutPartialData writes
    write_transfer(tile_addr(0, REG_TX_DATA), 32'h1234_5678, 4'b1111, OPCODE_TL_A_PUT_FULL_DATA, 4'h3);
    write_transfer(tile_addr(0, REG_TX_DATA), 32'h0000_AA00, 4'b0010, OPCODE_TL_A_PUT_PARTIAL_DATA, 4'h4);
    read_transfer(tile_addr(0, REG_TX_DATA), rd, 4'h5);
    if (rd !== 32'h1234_AA78) $fatal(1, "TL PutPartialData byte write mismatch: %h", rd);
    write_transfer(tile_addr(0, REG_TX_DATA), 32'hBEEF_0000, 4'b1100, OPCODE_TL_A_PUT_PARTIAL_DATA, 4'h6);
    read_transfer(tile_addr(0, REG_TX_DATA), rd, 4'h7);
    if (rd !== 32'hBEEF_AA78) $fatal(1, "TL PutPartialData halfword write mismatch: %h", rd);

    // Multi-hop, reverse, loopback, and diagonal NoC packets + IRQ
    send_and_verify_packet(0, 3, 32'hDEAD_BEEF, 1'b1);
    send_and_verify_packet(3, 0, 32'hCAFE_BABE, 1'b0);
    send_and_verify_packet(1, 1, 32'h1357_9BDF, 1'b1);
    send_and_verify_packet(2, 1, 32'hA55A_1234, 1'b1);

    // Protocol error checks (d_denied / d_corrupt)
    read_transfer(BASE_ADDR + 32'h0000_0400, rd, 4'h8, 1'b1);
    write_transfer(tile_addr(0, REG_TX_DEST), 32'h0000_0004, 4'b1111, OPCODE_TL_A_PUT_FULL_DATA, 4'h9, 1'b1);
    write_transfer(tile_addr(0, REG_NODE_INFO), 32'h5555_5555, 4'b1111, OPCODE_TL_A_PUT_FULL_DATA, 4'hA, 1'b1);
  endtask
endinterface
