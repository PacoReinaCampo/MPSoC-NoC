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
//              UVM PERIPHERAL Sequence                                       //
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

// Build the test stimulus in issue order.
class peripheral_uvm_sequence extends uvm_sequence #(peripheral_uvm_sequence_item);
  `uvm_object_utils(peripheral_uvm_sequence)

  // Tile address range for register access.
  localparam logic [31:0] BASE_ADDR = 32'h0000_0180;
  localparam logic [31:0] REG_TX_DATA = 32'h0000_0000;
  localparam logic [31:0] REG_TX_DEST = 32'h0000_0004;
  localparam logic [31:0] REG_COMMAND = 32'h0000_0008;
  localparam logic [31:0] REG_RX_DATA = 32'h0000_000C;
  localparam logic [31:0] REG_RX_SOURCE = 32'h0000_0010;
  localparam logic [31:0] REG_STATUS = 32'h0000_0014;
  localparam logic [31:0] REG_IRQ_ENABLE = 32'h0000_0018;
  localparam logic [31:0] REG_NODE_INFO = 32'h0000_001C;

  // Number of stimulus iterations.
  int count = 4;

  // Initialize the UVM object identity.
  function new(input string name = "peripheral_uvm_sequence"  /* UVM instance name. */);
    super.new(name);
  endfunction

  // Map a register offset into the selected 32-byte tile window.
  function logic [31:0] tile_addr(input int tile,  // Tile index.
                                  input logic [31:0] reg_off);  // Byte offset within the tile.
    return BASE_ADDR + (tile * 32) + reg_off;
  endfunction

  // Count the transfers that the scoreboard must observe.
  function int total_transactions();
    return 8 + (4 * count) + 50 + 5;
  endfunction

  // Issue a halfword transfer with byte enables.
  task do_hw(input logic [31:0] addr,  // Target address.
             input logic [15:0] data,  // Transfer payload.
             input logic [1:0] we,  // Byte write enables.
             input bit is_wr,  // Select a write transfer.
             input int wait_c = 0);  // Delay after the transfer in cycles.
    // Sequence item for the current transfer.
    peripheral_uvm_sequence_item item = peripheral_uvm_sequence_item::type_id::create("item");
    start_item(item);
    item.addr        = addr;
    item.wdata       = {16'h0, data};
    item.strb        = {2'b00, we};
    item.is_write    = is_wr;
    item.wait_cycles = wait_c;
    finish_item(item);
  endtask

  // Issue a word write as two halfword transfers.
  task do_w32(input logic [31:0] addr,  // Target address.
              input logic [31:0] data,  // Transfer payload.
              input int wait_c = 0);  // Delay after the transfer in cycles.
    do_hw(addr, data[15:0], 2'b11, 1'b1, 0);
    do_hw(addr + 32'd2, data[31:16], 2'b11, 1'b1, wait_c);
  endtask

  // Issue a word read as two halfword transfers.
  task do_r32(input logic [31:0] addr  /* Target address. */);
    do_hw(addr, 16'h0, 2'b00, 1'b0, 0);
    do_hw(addr + 32'd2, 16'h0, 2'b00, 1'b0, 0);
  endtask

  // Program the source, then inspect receive status and interrupt behavior.
  task send_packet(input int src_tile,  // Transmitting tile.
                   input int dst_tile,  // Receiving tile.
                   input logic [31:0] payload,  // Transmit data word.
                   input bit irq_first);  // Enable the interrupt before transmission.
    if (irq_first) begin
      do_w32(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0001);
    end
    do_w32(tile_addr(src_tile, REG_TX_DATA), payload);
    do_w32(tile_addr(src_tile, REG_TX_DEST), dst_tile[31:0]);
    do_hw(tile_addr(src_tile, REG_COMMAND), 16'h0001, 2'b11, 1'b1, 32);
    if (!irq_first) begin
      do_r32(tile_addr(dst_tile, REG_STATUS));
      do_w32(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0001);
    end
    do_r32(tile_addr(dst_tile, REG_STATUS));
    do_r32(tile_addr(dst_tile, REG_RX_SOURCE));
    do_r32(tile_addr(dst_tile, REG_RX_DATA));
    do_r32(tile_addr(dst_tile, REG_STATUS));
    do_w32(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0000);
  endtask

  // Submit requests to the sequencer in test order.
  task body();
    // Randomized request for the next register access.
    peripheral_uvm_sequence_item rnd_item;
    for (int t = 0; t < 4; t++) begin
      do_r32(tile_addr(t, REG_NODE_INFO));
    end
    for (int i = 0; i < count; i++) begin
      rnd_item = peripheral_uvm_sequence_item::type_id::create("rnd_item");
      if (!rnd_item.randomize()) `uvm_fatal(get_type_name(), "Randomization failed")
      do_hw(rnd_item.addr, rnd_item.wdata[15:0], (i == 1) ? 2'b10 : 2'b11, 1'b1, 0);
      do_hw(rnd_item.addr + 32'd2, rnd_item.wdata[31:16], (i == 2) ? 2'b01 : 2'b11, 1'b1, 0);
      do_r32(rnd_item.addr);
    end
    send_packet(0, 3, 32'hDEAD_BEEF, 1'b1);
    send_packet(3, 0, 32'hCAFE_BABE, 1'b0);
    send_packet(1, 1, 32'h1357_9BDF, 1'b1);
    do_hw(BASE_ADDR + 32'h0000_0400, 16'h0, 2'b00, 1'b0, 0);
    do_w32(tile_addr(0, REG_TX_DEST), 32'h0000_0004);
    do_w32(tile_addr(0, REG_NODE_INFO), 32'h5555_5555);
  endtask
endclass
