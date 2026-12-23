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
//              Classes PERIPHERAL Generator Class                            //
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

// Construct the stimulus transactions.
class peripheral_generator;
  // Tile address range for register access.
  localparam logic [31:0] BASE_ADDR = 32'h0000_0000;
  localparam logic [31:0] REG_TX_DATA = 32'h0000_0000;
  localparam logic [31:0] REG_TX_DEST = 32'h0000_0004;
  localparam logic [31:0] REG_COMMAND = 32'h0000_0008;
  localparam logic [31:0] REG_RX_DATA = 32'h0000_000C;
  localparam logic [31:0] REG_RX_SOURCE = 32'h0000_0010;
  localparam logic [31:0] REG_STATUS = 32'h0000_0014;
  localparam logic [31:0] REG_IRQ_ENABLE = 32'h0000_0018;
  localparam logic [31:0] REG_NODE_INFO = 32'h0000_001C;

  // Number of stimulus iterations.
  int count;
  mailbox #(peripheral_transaction) generator_to_driver;

  // Initialize the generator with its test resources.
  function new(input mailbox#(peripheral_transaction) generator_to_driver  /* Queue of generated requests. */);
    this.generator_to_driver = generator_to_driver;
    this.count               = 4;
  endfunction

  // Map a register offset into the selected 32-byte tile window.
  function logic [31:0] tile_addr(input int tile,  // Tile index.
                                  input logic [31:0] reg_off);  // Byte offset within the tile.
    return BASE_ADDR + (tile * 32) + reg_off;
  endfunction

  // Count the transfers that the scoreboard must observe.
  function int total_transactions();
    // 4 NODE_INFO + 2*count TX_DATA R/W + 3 packets (9 + 10 + 9 = 28) + 3 errors
    return 4 + (2 * count) + 28 + 3;
  endfunction

  // Enqueue a register access with optional recovery cycles.
  task put_txn(input logic [31:0] addr,  // Target address.
               input logic [31:0] wdata,  // Write payload.
               input logic [3:0] strb,  // Write byte strobes.
               input bit is_wr,  // Select a write transfer.
               input int wait_c = 0);  // Delay after the transfer in cycles.
    // Current transfer and its sampled bus values.
    peripheral_transaction tr = new();
    tr.addr        = addr;
    tr.wdata       = wdata;
    tr.strb        = strb;
    tr.is_write    = is_wr;
    tr.wait_cycles = wait_c;
    generator_to_driver.put(tr);
  endtask

  // Program the source, then inspect receive status and interrupt behavior.
  task send_packet(input int src_tile,  // Transmitting tile.
                   input int dst_tile,  // Receiving tile.
                   input logic [31:0] payload,  // Transmit data word.
                   input bit irq_first);  // Enable the interrupt before transmission.
    if (irq_first) begin
      put_txn(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0001, 4'hF, 1'b1);
    end
    put_txn(tile_addr(src_tile, REG_TX_DATA), payload, 4'hF, 1'b1);
    put_txn(tile_addr(src_tile, REG_TX_DEST), dst_tile[31:0], 4'hF, 1'b1);
    put_txn(tile_addr(src_tile, REG_COMMAND), 32'h0000_0001, 4'hF, 1'b1, 32);
    if (!irq_first) begin
      put_txn(tile_addr(dst_tile, REG_STATUS), 32'h0, 4'hF, 1'b0);
      put_txn(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0001, 4'hF, 1'b1);
    end
    put_txn(tile_addr(dst_tile, REG_STATUS), 32'h0, 4'hF, 1'b0);
    put_txn(tile_addr(dst_tile, REG_RX_SOURCE), 32'h0, 4'hF, 1'b0);
    put_txn(tile_addr(dst_tile, REG_RX_DATA), 32'h0, 4'hF, 1'b0);
    put_txn(tile_addr(dst_tile, REG_STATUS), 32'h0, 4'hF, 1'b0);
    put_txn(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0000, 4'hF, 1'b1);
  endtask

  // Produce the directed and randomized stimulus.
  task run();
    // Generated write and associated transaction data.
    peripheral_transaction wr_tr;
    // 1. Geometry discovery (NODE_INFO for tiles 0..3)
    for (int t = 0; t < 4; t++) begin
      put_txn(tile_addr(t, REG_NODE_INFO), 32'h0, 4'hF, 1'b0);
    end
    // 2. Constrained-random TX_DATA writes (full & partial strobes) + readback
    for (int i = 0; i < count; i++) begin
      wr_tr = new();
      if (!wr_tr.randomize()) $fatal(1, "Randomization failed");
      wr_tr.is_write    = 1'b1;
      wr_tr.strb        = (i == 0) ? 4'b1111 : ((i == 1) ? 4'b0011 : ((i == 2) ? 4'b0001 : 4'b1111));
      wr_tr.wait_cycles = 0;
      generator_to_driver.put(wr_tr);
      put_txn(wr_tr.addr, 32'h0, 4'hF, 1'b0);
    end
    // 3. Multi-hop, reverse (masked->unmasked IRQ), and loopback NoC packets
    send_packet(0, 3, 32'hDEAD_BEEF, 1'b1);
    send_packet(3, 0, 32'hCAFE_BABE, 1'b0);
    send_packet(1, 1, 32'h1357_9BDF, 1'b1);
    // 4. Protocol error checks: OOB, invalid TX_DEST, read-only NODE_INFO
    put_txn(BASE_ADDR + 32'h0000_0400, 32'h0, 4'hF, 1'b0);
    put_txn(tile_addr(0, REG_TX_DEST), 32'h0000_0004, 4'hF, 1'b1);
    put_txn(tile_addr(0, REG_NODE_INFO), 32'h5555_5555, 4'hF, 1'b1);
  endtask
endclass
