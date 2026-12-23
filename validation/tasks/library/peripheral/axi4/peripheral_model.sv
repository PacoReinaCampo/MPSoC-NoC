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

import peripheral_axi4_pkg::*;

// Bundle AXI4 requests and responses for the test environment.
interface peripheral_design_if #(
  // Bus width and target configuration.
  parameter int          ID_WIDTH  = 4,
  parameter logic [31:0] BASE_ADDR = 32'h0000_0000
) (
  // Clock for the AXI4 transfer interface.
  input logic aclk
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

  // AXI4 reset, request and response signals.
  logic                aresetn;
  logic                irq;
  logic [ID_WIDTH-1:0] awid;
  logic [        31:0] awaddr;
  logic [         7:0] awlen;
  logic [         2:0] awsize;
  logic [         1:0] awburst;
  logic                awlock;
  logic [         3:0] awcache;
  logic [         2:0] awprot;
  logic [         3:0] awqos;
  logic [         3:0] awregion;
  logic                awvalid;
  logic                awready;
  logic [        31:0] wdata;
  logic [         3:0] wstrb;
  logic                wlast;
  logic                wvalid;
  logic                wready;
  logic [ID_WIDTH-1:0] bid;
  logic [         1:0] bresp;
  logic                bvalid;
  logic                bready;
  logic [ID_WIDTH-1:0] arid;
  logic [        31:0] araddr;
  logic [         7:0] arlen;
  logic [         2:0] arsize;
  logic [         1:0] arburst;
  logic                arlock;
  logic [         3:0] arcache;
  logic [         2:0] arprot;
  logic [         3:0] arqos;
  logic [         3:0] arregion;
  logic                arvalid;
  logic                arready;
  logic [ID_WIDTH-1:0] rid;
  logic [        31:0] rdata;
  logic [         1:0] rresp;
  logic                rlast;
  logic                rvalid;
  logic                rready;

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
    aresetn  = 1'b0;
    awid     = '0;
    awaddr   = 32'h0;
    awlen    = 8'h0;
    awsize   = AXI_BURST_SIZE_WORD;
    awburst  = AXI_BURST_TYPE_INCR;
    awlock   = 1'b0;
    awcache  = 4'h0;
    awprot   = AXI_PROTECTION_NORMAL;
    awqos    = 4'h0;
    awregion = 4'h0;
    awvalid  = 1'b0;
    wdata    = 32'h0;
    wstrb    = 4'h0;
    wlast    = 1'b0;
    wvalid   = 1'b0;
    bready   = 1'b0;
    arid     = '0;
    araddr   = 32'h0;
    arlen    = 8'h0;
    arsize   = AXI_BURST_SIZE_WORD;
    arburst  = AXI_BURST_TYPE_INCR;
    arlock   = 1'b0;
    arcache  = 4'h0;
    arprot   = AXI_PROTECTION_NORMAL;
    arqos    = 4'h0;
    arregion = 4'h0;
    arvalid  = 1'b0;
    rready   = 1'b0;
    repeat (2) @(negedge aclk);
    if (irq !== 1'b0 || bvalid !== 1'b0 || rvalid !== 1'b0)
      $fatal(1, "AXI4 reset state failed (irq=%b bvalid=%b rvalid=%b)", irq, bvalid, rvalid);
    aresetn = 1'b1;
    @(negedge aclk);
  endtask

  // Issue a bus write and observe the response.
  task automatic write_transfer(input logic [31:0] address,  // Transfer address.
                                input logic [31:0] data,  // Transfer payload.
                                input logic [3:0] strb = 4'hF,  // Write byte strobes.
                                input logic [ID_WIDTH-1:0] id = 4'h3,  // AXI transaction identifier.
                                input logic [1:0] exp_resp = AXI_RESPONSE_OKAY,  // Expected bus response.
                                input bit w_before = 1'b0);  // Present write data before the address.
    if (w_before) begin
      // Exercise W arriving before AW
      @(negedge aclk);
      wdata  = data;
      wstrb  = strb;
      wlast  = 1'b1;
      wvalid = 1'b1;
      do @(posedge aclk); while (!wready);
      @(negedge aclk);
      wvalid  = 1'b0;
      awid    = id;
      awaddr  = address;
      awlen   = 8'h0;
      awsize  = AXI_BURST_SIZE_WORD;
      awburst = AXI_BURST_TYPE_INCR;
      awvalid = 1'b1;
      do @(posedge aclk); while (!awready);
      @(negedge aclk);
      awvalid = 1'b0;
    end else begin
      @(negedge aclk);
      awid    = id;
      awaddr  = address;
      awlen   = 8'h0;
      awsize  = AXI_BURST_SIZE_WORD;
      awburst = AXI_BURST_TYPE_INCR;
      awvalid = 1'b1;
      wdata   = data;
      wstrb   = strb;
      wlast   = 1'b1;
      wvalid  = 1'b1;
      begin
        // Track address and data acceptance independently.
        bit aw_done;
        bit w_done;
        aw_done = 1'b0;
        w_done  = 1'b0;
        while (!aw_done || !w_done) begin
          @(posedge aclk);
          if (awvalid && awready) aw_done = 1'b1;
          if (wvalid && wready) w_done = 1'b1;
          @(negedge aclk);
          if (aw_done) awvalid = 1'b0;
          if (w_done) wvalid = 1'b0;
        end
      end
    end
    bready = 1'b1;
    do @(posedge aclk); while (!bvalid);
    if (bid !== id || bresp !== exp_resp)
      $fatal(1, "AXI4 write at %h failed (bid=%h exp=%h bresp=%b exp=%b)", address, bid, id, bresp, exp_resp);
    @(negedge aclk);
    bready = 1'b0;
  endtask

  // Issue a bus read and sample the response.
  task automatic read_transfer(input logic [31:0] address,  // Transfer address.
                               output logic [31:0] rdata_out,  // Captured read data.
                               input logic [ID_WIDTH-1:0] id = 4'h5,  // AXI transaction identifier.
                               input logic [1:0] exp_resp = AXI_RESPONSE_OKAY);  // Expected bus response.
    @(negedge aclk);
    arid    = id;
    araddr  = address;
    arlen   = 8'h0;
    arsize  = AXI_BURST_SIZE_WORD;
    arburst = AXI_BURST_TYPE_INCR;
    arvalid = 1'b1;
    do @(posedge aclk); while (!arready);
    @(negedge aclk);
    arvalid = 1'b0;
    rready  = 1'b1;
    do @(posedge aclk); while (!rvalid);
    if (rid !== id || rresp !== exp_resp || rlast !== 1'b1)
      $fatal(
        1, "AXI4 read at %h failed (rid=%h exp=%h rresp=%b exp=%b rlast=%b)", address, rid, id, rresp, exp_resp, rlast
      );
    rdata_out = rdata;
    @(negedge aclk);
    rready = 1'b0;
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
      if (irq !== 1'b0) $fatal(1, "AXI4 IRQ must be low before packet arrival");
    end
    write_transfer(tile_addr(src_tile, REG_TX_DATA), payload);
    write_transfer(tile_addr(src_tile, REG_TX_DEST), dst_tile[31:0]);
    write_transfer(tile_addr(src_tile, REG_COMMAND), 32'h0000_0001);
    arrived = 1'b0;
    for (int cyc = 0; cyc < 100; cyc++) begin
      @(posedge aclk);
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
    if (!arrived) $fatal(1, "AXI4 packet timeout %0d -> %0d", src_tile, dst_tile);
    if (!irq_first) begin
      if (irq !== 1'b0) $fatal(1, "AXI4 IRQ asserted while masked");
      write_transfer(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0001);
      @(negedge aclk);
      if (irq !== 1'b1) $fatal(1, "AXI4 IRQ did not assert on unmask");
    end
    read_transfer(tile_addr(dst_tile, REG_STATUS), rd);
    if (rd[1] !== 1'b1) $fatal(1, "AXI4 STATUS.rx_valid not set");
    read_transfer(tile_addr(dst_tile, REG_RX_SOURCE), rd);
    if (rd !== src_tile[31:0]) $fatal(1, "AXI4 RX_SOURCE mismatch: got %0d exp %0d", rd, src_tile);
    if (irq !== 1'b1) $fatal(1, "AXI4 IRQ cleared prematurely by RX_SOURCE read");
    read_transfer(tile_addr(dst_tile, REG_RX_DATA), rd);
    if (rd !== payload) $fatal(1, "AXI4 RX_DATA mismatch: got %h exp %h", rd, payload);
    @(negedge aclk);
    if (irq !== 1'b0) $fatal(1, "AXI4 IRQ did not clear after RX_DATA pop");
    read_transfer(tile_addr(dst_tile, REG_STATUS), rd);
    if (rd[1] !== 1'b0) $fatal(1, "AXI4 STATUS.rx_valid did not clear after pop");
    write_transfer(tile_addr(dst_tile, REG_IRQ_ENABLE), 32'h0000_0000);
  endtask

  // Reset the bus and exercise the directed access scenarios.
  task automatic run;
    // Readback value used by the register checks.
    logic [31:0] rd;
    reset_bus();
    read_transfer(tile_addr(0, REG_NODE_INFO), rd, 4'h1);
    if (rd !== exp_node_info(0)) $fatal(1, "AXI4 NODE_INFO[0] mismatch: %h", rd);
    read_transfer(tile_addr(3, REG_NODE_INFO), rd, 4'h2);
    if (rd !== exp_node_info(3)) $fatal(1, "AXI4 NODE_INFO[3] mismatch: %h", rd);

    // Full, partial WSTRB, and W-before-AW ordering writes
    write_transfer(tile_addr(0, REG_TX_DATA), 32'h1234_5678, 4'b1111, 4'h3, AXI_RESPONSE_OKAY, 1'b0);
    write_transfer(tile_addr(0, REG_TX_DATA), 32'h0000_AA00, 4'b0010, 4'h4, AXI_RESPONSE_OKAY, 1'b1);
    read_transfer(tile_addr(0, REG_TX_DATA), rd, 4'h5);
    if (rd !== 32'h1234_AA78) $fatal(1, "AXI4 W-before-AW byte write mismatch: %h", rd);
    write_transfer(tile_addr(0, REG_TX_DATA), 32'hBEEF_0000, 4'b1100, 4'h6, AXI_RESPONSE_OKAY, 1'b0);
    read_transfer(tile_addr(0, REG_TX_DATA), rd, 4'h7);
    if (rd !== 32'hBEEF_AA78) $fatal(1, "AXI4 halfword write mismatch: %h", rd);

    // Multi-hop, reverse, loopback, and diagonal NoC packets + IRQ
    send_and_verify_packet(0, 3, 32'hDEAD_BEEF, 1'b1);
    send_and_verify_packet(3, 0, 32'hCAFE_BABE, 1'b0);
    send_and_verify_packet(1, 1, 32'h1357_9BDF, 1'b1);
    send_and_verify_packet(2, 1, 32'hA55A_1234, 1'b1);

    // Protocol error checks (DECERR on OOB, SLVERR on invalid dest / RO write)
    read_transfer(BASE_ADDR + 32'h0000_0400, rd, 4'h8, AXI_RESPONSE_DECODE_ERROR);
    write_transfer(tile_addr(0, REG_TX_DEST), 32'h0000_0004, 4'b1111, 4'h9, AXI_RESPONSE_SLAVE_ERROR);
    write_transfer(tile_addr(0, REG_NODE_INFO), 32'h5555_5555, 4'b1111, 4'hA, AXI_RESPONSE_SLAVE_ERROR);
  endtask
endinterface
