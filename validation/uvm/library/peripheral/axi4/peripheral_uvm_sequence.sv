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
//              AMBA4 AXI4 Bus Interface                                      //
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

class peripheral_uvm_sequence extends uvm_sequence #(peripheral_uvm_sequence_item);
  `uvm_object_utils(peripheral_uvm_sequence)

  localparam logic [31:0] BASE_ADDR      = 32'h0000_0000;
  localparam logic [31:0] REG_TX_DATA    = 32'h0000_0000;
  localparam logic [31:0] REG_TX_DEST    = 32'h0000_0004;
  localparam logic [31:0] REG_COMMAND    = 32'h0000_0008;
  localparam logic [31:0] REG_RX_DATA    = 32'h0000_000C;
  localparam logic [31:0] REG_RX_SOURCE  = 32'h0000_0010;
  localparam logic [31:0] REG_STATUS     = 32'h0000_0014;
  localparam logic [31:0] REG_IRQ_ENABLE = 32'h0000_0018;
  localparam logic [31:0] REG_NODE_INFO  = 32'h0000_001C;

  int count = 4;

  function new(string name = "peripheral_uvm_sequence");
    super.new(name);
  endfunction

  function logic [31:0] tile_addr(int tile, logic [31:0] reg_off);
    return BASE_ADDR + (tile * 32) + reg_off;
  endfunction

  function int total_transactions();
    return 4 + (2 * count) + 28 + 3;
  endfunction

  task do_txn(logic [31:0] addr, logic [31:0] wdata, logic [3:0] strb, bit is_wr, int wait_c = 0);
    peripheral_uvm_sequence_item item = peripheral_uvm_sequence_item::type_id::create("item");
    start_item(item);
    item.addr        = addr;
    item.wdata       = wdata;
    item.strb        = strb;
    item.is_write    = is_wr;
    item.wait_cycles = wait_c;
    finish_item(item);
  endtask

  task send_packet(int src_tile, int dst_tile, logic [31:0] payload, bit irq_first);
    if (irq_first) begin
      do_txn(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0001, 4'hF, 1'b1);
    end
    do_txn(tile_addr(src_tile, REG_TX_DATA), payload, 4'hF, 1'b1);
    do_txn(tile_addr(src_tile, REG_TX_DEST), dst_tile[31:0], 4'hF, 1'b1);
    do_txn(tile_addr(src_tile, REG_COMMAND), 32'h0000_0001, 4'hF, 1'b1, 32);
    if (!irq_first) begin
      do_txn(tile_addr(dst_tile, REG_STATUS), 32'h0, 4'hF, 1'b0);
      do_txn(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0001, 4'hF, 1'b1);
    end
    do_txn(tile_addr(dst_tile, REG_STATUS),     32'h0, 4'hF, 1'b0);
    do_txn(tile_addr(dst_tile, REG_RX_SOURCE),  32'h0, 4'hF, 1'b0);
    do_txn(tile_addr(dst_tile, REG_RX_DATA),    32'h0, 4'hF, 1'b0);
    do_txn(tile_addr(dst_tile, REG_STATUS),     32'h0, 4'hF, 1'b0);
    do_txn(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0000, 4'hF, 1'b1);
  endtask

  task body();
    peripheral_uvm_sequence_item wr_item;
    for (int t = 0; t < 4; t++) begin
      do_txn(tile_addr(t, REG_NODE_INFO), 32'h0, 4'hF, 1'b0);
    end
    for (int i = 0; i < count; i++) begin
      wr_item = peripheral_uvm_sequence_item::type_id::create("wr_item");
      start_item(wr_item);
      if (!wr_item.randomize()) `uvm_fatal(get_type_name(), "Randomization failed")
      wr_item.is_write    = 1'b1;
      wr_item.strb        = (i == 0) ? 4'b1111 : ((i == 1) ? 4'b0011 : ((i == 2) ? 4'b0001 : 4'b1111));
      wr_item.wait_cycles = 0;
      finish_item(wr_item);
      do_txn(wr_item.addr, 32'h0, 4'hF, 1'b0);
    end
    send_packet(0, 3, 32'hDEAD_BEEF, 1'b1);
    send_packet(3, 0, 32'hCAFE_BABE, 1'b0);
    send_packet(1, 1, 32'h1357_9BDF, 1'b1);
    do_txn(BASE_ADDR + 32'h0000_0400, 32'h0,          4'hF, 1'b0);
    do_txn(tile_addr(0, REG_TX_DEST), 32'h0000_0004,  4'hF, 1'b1);
    do_txn(tile_addr(0, REG_NODE_INFO), 32'h5555_5555, 4'hF, 1'b1);
  endtask
endclass
