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
//              AMBA4 AHB-Lite Bus Interface                                  //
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

import peripheral_ahb4_pkg::*;

interface peripheral_design_if #(
  parameter logic [31:0] BASE_ADDR = 32'h0000_0000
) (
  input logic hclk
);
  logic        hresetn;
  logic        irq;
  logic        hsel;
  logic [31:0] haddr;
  logic [ 1:0] htrans;
  logic        hwrite;
  logic [ 2:0] hsize;
  logic [ 2:0] hburst;
  logic [ 3:0] hprot;
  logic        hmastlock;
  logic [31:0] hwdata;
  logic        hready;
  logic [31:0] hrdata;
  logic        hreadyout;
  logic        hresp;

  assign hready = hreadyout;

  localparam logic [31:0] REG_TX_DATA    = 32'h0000_0000;
  localparam logic [31:0] REG_TX_DEST    = 32'h0000_0004;
  localparam logic [31:0] REG_COMMAND    = 32'h0000_0008;
  localparam logic [31:0] REG_RX_DATA    = 32'h0000_000C;
  localparam logic [31:0] REG_RX_SOURCE  = 32'h0000_0010;
  localparam logic [31:0] REG_STATUS     = 32'h0000_0014;
  localparam logic [31:0] REG_IRQ_ENABLE = 32'h0000_0018;
  localparam logic [31:0] REG_NODE_INFO  = 32'h0000_001C;

  function automatic logic [31:0] tile_addr(input int tile, input logic [31:0] reg_off);
    return BASE_ADDR + (tile * 32) + reg_off;
  endfunction

  function automatic logic [31:0] exp_node_info(input int tile);
    return {4'd0, 4'd0, 8'd2, 8'd2, tile[7:0]};
  endfunction

  task automatic reset_bus;
    hresetn   = 1'b0;
    hsel      = 1'b0;
    haddr     = 32'h0;
    htrans    = HTRANS_IDLE;
    hwrite    = 1'b0;
    hsize     = HSIZE_WORD;
    hburst    = HBURST_SINGLE;
    hprot     = HPROT_DATA;
    hmastlock = 1'b0;
    hwdata    = 32'h0;
    repeat (2) @(negedge hclk);
    if (hreadyout !== 1'b1 || hresp !== HRESP_OKAY || irq !== 1'b0)
      $fatal(1, "AHB4 reset state failed (hreadyout=%b hresp=%b irq=%b)", hreadyout, hresp, irq);
    hresetn = 1'b1;
    @(negedge hclk);
  endtask

  task automatic write_transfer(
    input logic [31:0] address,
    input logic [31:0] data,
    input logic [ 2:0] size    = HSIZE_WORD,
    input bit          exp_err = 1'b0
  );
    @(negedge hclk);
    hsel   = 1'b1;
    haddr  = address;
    htrans = HTRANS_NONSEQ;
    hwrite = 1'b1;
    hsize  = size;
    @(posedge hclk);
    @(negedge hclk);
    hsel   = 1'b0;
    htrans = HTRANS_IDLE;
    hwrite = 1'b0;
    hwdata = data;
    if (exp_err) begin
      if (hreadyout !== 1'b0 || hresp !== HRESP_ERROR)
        $fatal(1, "AHB4 write error beat 1 failed at %h (hreadyout=%b hresp=%b)", address, hreadyout, hresp);
      @(posedge hclk);
      @(negedge hclk);
      if (hreadyout !== 1'b1 || hresp !== HRESP_ERROR)
        $fatal(1, "AHB4 write error beat 2 failed at %h (hreadyout=%b hresp=%b)", address, hreadyout, hresp);
      @(posedge hclk);
    end else begin
      if (hreadyout !== 1'b1 || hresp !== HRESP_OKAY)
        $fatal(1, "AHB4 write at %h failed (hreadyout=%b hresp=%b)", address, hreadyout, hresp);
      @(posedge hclk);
    end
  endtask

  task automatic read_transfer(
    input  logic [31:0] address,
    output logic [31:0] rdata_out,
    input  bit          exp_err = 1'b0
  );
    @(negedge hclk);
    hsel   = 1'b1;
    haddr  = address;
    htrans = HTRANS_NONSEQ;
    hwrite = 1'b0;
    hsize  = HSIZE_WORD;
    @(posedge hclk);
    @(negedge hclk);
    hsel   = 1'b0;
    htrans = HTRANS_IDLE;
    if (exp_err) begin
      if (hreadyout !== 1'b0 || hresp !== HRESP_ERROR)
        $fatal(1, "AHB4 read error beat 1 failed at %h (hreadyout=%b hresp=%b)", address, hreadyout, hresp);
      @(posedge hclk);
      @(negedge hclk);
      if (hreadyout !== 1'b1 || hresp !== HRESP_ERROR)
        $fatal(1, "AHB4 read error beat 2 failed at %h (hreadyout=%b hresp=%b)", address, hreadyout, hresp);
      @(posedge hclk);
      rdata_out = 32'h0;
    end else begin
      if (hreadyout !== 1'b1 || hresp !== HRESP_OKAY)
        $fatal(1, "AHB4 read at %h failed (hreadyout=%b hresp=%b)", address, hreadyout, hresp);
      rdata_out = hrdata;
      @(posedge hclk);
    end
  endtask

  task automatic send_and_verify_packet(
    input int          src_tile,
    input int          dst_tile,
    input logic [31:0] payload,
    input bit          irq_first
  );
    logic [31:0] rd;
    bit          arrived;
    if (irq_first) begin
      write_transfer(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0001);
      if (irq !== 1'b0) $fatal(1, "AHB4 IRQ must be low before packet arrival");
    end
    write_transfer(tile_addr(src_tile, REG_TX_DATA), payload);
    write_transfer(tile_addr(src_tile, REG_TX_DEST), dst_tile[31:0]);
    write_transfer(tile_addr(src_tile, REG_COMMAND), 32'h0000_0001);
    arrived = 1'b0;
    for (int cyc = 0; cyc < 100; cyc++) begin
      @(posedge hclk);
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
    if (!arrived) $fatal(1, "AHB4 packet timeout %0d -> %0d", src_tile, dst_tile);
    if (!irq_first) begin
      if (irq !== 1'b0) $fatal(1, "AHB4 IRQ asserted while masked");
      write_transfer(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0001);
      @(negedge hclk);
      if (irq !== 1'b1) $fatal(1, "AHB4 IRQ did not assert on unmask");
    end
    read_transfer(tile_addr(dst_tile, REG_STATUS), rd);
    if (rd[1] !== 1'b1) $fatal(1, "AHB4 STATUS.rx_valid not set");
    read_transfer(tile_addr(dst_tile, REG_RX_SOURCE), rd);
    if (rd !== src_tile[31:0]) $fatal(1, "AHB4 RX_SOURCE mismatch: got %0d exp %0d", rd, src_tile);
    if (irq !== 1'b1) $fatal(1, "AHB4 IRQ cleared prematurely by RX_SOURCE read");
    read_transfer(tile_addr(dst_tile, REG_RX_DATA), rd);
    if (rd !== payload) $fatal(1, "AHB4 RX_DATA mismatch: got %h exp %h", rd, payload);
    @(negedge hclk);
    if (irq !== 1'b0) $fatal(1, "AHB4 IRQ did not clear after RX_DATA pop");
    read_transfer(tile_addr(dst_tile, REG_STATUS), rd);
    if (rd[1] !== 1'b0) $fatal(1, "AHB4 STATUS.rx_valid did not clear after pop");
    write_transfer(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0000);
  endtask

  task automatic run;
    logic [31:0] rd;
    reset_bus();
    read_transfer(tile_addr(0, REG_NODE_INFO), rd);
    if (rd !== exp_node_info(0)) $fatal(1, "AHB4 NODE_INFO[0] mismatch: %h", rd);
    read_transfer(tile_addr(3, REG_NODE_INFO), rd);
    if (rd !== exp_node_info(3)) $fatal(1, "AHB4 NODE_INFO[3] mismatch: %h", rd);

    // Full and partial register writes
    write_transfer(tile_addr(0, REG_TX_DATA), 32'h1234_5678, HSIZE_WORD);
    write_transfer(tile_addr(0, REG_TX_DATA) + 32'd1, 32'h0000_AA00, HSIZE_BYTE);
    read_transfer (tile_addr(0, REG_TX_DATA), rd);
    if (rd !== 32'h1234_AA78) $fatal(1, "AHB4 byte write mismatch: %h", rd);
    write_transfer(tile_addr(0, REG_TX_DATA) + 32'd2, 32'hBEEF_0000, HSIZE_HWORD);
    read_transfer (tile_addr(0, REG_TX_DATA), rd);
    if (rd !== 32'hBEEF_AA78) $fatal(1, "AHB4 halfword write mismatch: %h", rd);

    // Multi-hop, reverse, loopback, and diagonal NoC packets + IRQ
    send_and_verify_packet(0, 3, 32'hDEAD_BEEF, 1'b1);
    send_and_verify_packet(3, 0, 32'hCAFE_BABE, 1'b0);
    send_and_verify_packet(1, 1, 32'h1357_9BDF, 1'b1);
    send_and_verify_packet(2, 1, 32'hA55A_1234, 1'b1);

    // Protocol error checks (2-cycle AHB4 ERROR)
    read_transfer (BASE_ADDR + 32'h0000_0400, rd, 1'b1);
    write_transfer(tile_addr(0, REG_TX_DEST), 32'h0000_0004, HSIZE_WORD, 1'b1);
    write_transfer(tile_addr(0, REG_NODE_INFO), 32'h5555_5555, HSIZE_WORD, 1'b1);
  endtask
endinterface
