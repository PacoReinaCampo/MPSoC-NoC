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
//              BackBone (openMSP430 16-bit) Bus Interface                    //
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

import peripheral_bb_pkg::*;

// Bundle BB requests and responses for the test environment.
interface peripheral_design_if #(
  // Register window base address.
  parameter logic [31:0] BASE_ADDR = 32'h0000_0180
) (
  // Clock for the BB transfer interface.
  input logic mclk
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

  // BB reset, request and response signals.
  logic                     puc_rst;
  logic                     irq;
  logic [BB_ADDR_WIDTH-1:0] per_addr;
  logic                     per_en;
  logic [  BB_WE_WIDTH-1:0] per_we;
  logic [BB_DATA_WIDTH-1:0] per_din;
  logic [BB_DATA_WIDTH-1:0] per_dout;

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
    puc_rst  = 1'b1;
    per_addr = '0;
    per_en   = 1'b0;
    per_we   = 2'b00;
    per_din  = 16'h0000;
    repeat (2) @(negedge mclk);
    if (irq !== 1'b0 || per_dout !== 16'h0000) $fatal(1, "BB reset state failed (irq=%b per_dout=%h)", irq, per_dout);
    puc_rst = 1'b0;
    @(negedge mclk);
  endtask

  // Write the selected bytes of a halfword.
  task automatic write16(input logic [31:0] byte_addr,  // Byte address of the halfword.
                         input logic [15:0] data,  // Transfer payload.
                         input logic [1:0] we = 2'b11);  // Byte write enables.
    @(negedge mclk);
    per_addr = byte_addr[14:1];
    per_en   = 1'b1;
    per_we   = we;
    per_din  = data;
    @(posedge mclk);
    @(negedge mclk);
    per_en = 1'b0;
    per_we = 2'b00;
  endtask

  // Sample a halfword at the selected register address.
  task automatic read16(input logic [31:0] byte_addr,  // Byte address of the halfword.
                        output logic [15:0] rdata_out);  // Captured read data.
    @(negedge mclk);
    per_addr = byte_addr[14:1];
    per_en   = 1'b1;
    per_we   = 2'b00;
    #1;
    rdata_out = per_dout;
    @(posedge mclk);
    @(negedge mclk);
    per_en = 1'b0;
  endtask

  // Issue a bus write and observe the response.
  task automatic write_transfer(input logic [31:0] address,  // Transfer address.
                                input logic [31:0] data);  // Transfer payload.
    write16(address, data[15:0], 2'b11);
    write16(address + 32'd2, data[31:16], 2'b11);
  endtask

  // Issue a bus read and sample the response.
  task automatic read_transfer(input logic [31:0] address,  // Transfer address.
                               output logic [31:0] rdata_out);  // Captured read data.
    // Low and high halves of the returned word.
    logic [15:0] lo;
    logic [15:0] hi;
    read16(address, lo);
    read16(address + 32'd2, hi);
    rdata_out = {hi, lo};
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
      if (irq !== 1'b0) $fatal(1, "BB IRQ must be low before packet arrival");
    end
    write_transfer(tile_addr(src_tile, REG_TX_DATA), payload);
    write_transfer(tile_addr(src_tile, REG_TX_DEST), dst_tile[31:0]);
    write16(tile_addr(src_tile, REG_COMMAND), 16'h0001, 2'b11);
    arrived = 1'b0;
    for (int cyc = 0; cyc < 100; cyc++) begin
      @(posedge mclk);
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
    if (!arrived) $fatal(1, "BB packet timeout %0d -> %0d", src_tile, dst_tile);
    if (!irq_first) begin
      if (irq !== 1'b0) $fatal(1, "BB IRQ asserted while masked");
      write_transfer(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0001);
      @(negedge mclk);
      if (irq !== 1'b1) $fatal(1, "BB IRQ did not assert on unmask");
    end
    read_transfer(tile_addr(dst_tile, REG_STATUS), rd);
    if (rd[1] !== 1'b1) $fatal(1, "BB STATUS.rx_valid not set");
    read_transfer(tile_addr(dst_tile, REG_RX_SOURCE), rd);
    if (rd !== src_tile[31:0]) $fatal(1, "BB RX_SOURCE mismatch: got %0d exp %0d", rd, src_tile);
    if (irq !== 1'b1) $fatal(1, "BB IRQ cleared prematurely by RX_SOURCE read");
    // Low-half RX_DATA read atomically pops and latches high half
    read_transfer(tile_addr(dst_tile, REG_RX_DATA), rd);
    if (rd !== payload) $fatal(1, "BB RX_DATA mismatch: got %h exp %h", rd, payload);
    @(negedge mclk);
    if (irq !== 1'b0) $fatal(1, "BB IRQ did not clear after RX_DATA pop");
    read_transfer(tile_addr(dst_tile, REG_STATUS), rd);
    if (rd[1] !== 1'b0) $fatal(1, "BB STATUS.rx_valid did not clear after pop");
    write_transfer(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0000);
  endtask

  // Reset the bus and exercise the directed access scenarios.
  task automatic run;
    // Readback value used by the register checks.
    logic [31:0] rd;
    logic [15:0] rd16;
    reset_bus();
    read_transfer(tile_addr(0, REG_NODE_INFO), rd);
    if (rd !== exp_node_info(0)) $fatal(1, "BB NODE_INFO[0] mismatch: %h", rd);
    read_transfer(tile_addr(3, REG_NODE_INFO), rd);
    if (rd !== exp_node_info(3)) $fatal(1, "BB NODE_INFO[3] mismatch: %h", rd);

    // 16-bit full & byte-enable writes
    write_transfer(tile_addr(0, REG_TX_DATA), 32'h1234_5678);
    write16(tile_addr(0, REG_TX_DATA), 16'hAA00, 2'b10);
    read_transfer(tile_addr(0, REG_TX_DATA), rd);
    if (rd !== 32'h1234_AA78) $fatal(1, "BB high-byte write mismatch: %h", rd);
    write16(tile_addr(0, REG_TX_DATA) + 32'd2, 16'hBEEF, 2'b11);
    read_transfer(tile_addr(0, REG_TX_DATA), rd);
    if (rd !== 32'hBEEF_AA78) $fatal(1, "BB upper-halfword write mismatch: %h", rd);

    // Multi-hop, reverse, loopback, and diagonal NoC packets + IRQ
    send_and_verify_packet(0, 3, 32'hDEAD_BEEF, 1'b1);
    send_and_verify_packet(3, 0, 32'hCAFE_BABE, 1'b0);
    send_and_verify_packet(1, 1, 32'h1357_9BDF, 1'b1);
    send_and_verify_packet(2, 1, 32'hA55A_1234, 1'b1);

    // BackBone OR-bus protocol checks: OOB returns 0, RO & invalid dest ignored
    read16(BASE_ADDR + 32'h0000_0400, rd16);
    if (rd16 !== 16'h0000) $fatal(1, "BB OOB read must drive 0 for OR-bus, got %h", rd16);
    write_transfer(tile_addr(0, REG_TX_DEST), 32'h0000_0002);
    write_transfer(tile_addr(0, REG_TX_DEST), 32'h0000_0007);
    read_transfer(tile_addr(0, REG_TX_DEST), rd);
    if (rd !== 32'h0000_0002) $fatal(1, "BB invalid TX_DEST should be ignored, got %h", rd);
    write_transfer(tile_addr(0, REG_NODE_INFO), 32'h5555_5555);
    read_transfer(tile_addr(0, REG_NODE_INFO), rd);
    if (rd !== exp_node_info(0)) $fatal(1, "BB RO NODE_INFO overwritten: %h", rd);
  endtask
endinterface
