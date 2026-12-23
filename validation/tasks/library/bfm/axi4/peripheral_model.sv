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
//              Tasks BFM Model Interface                                     //
//              AMBA4 AXI4 Bus Interface                                      //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2022-2025 by the author(s)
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
interface peripheral_design_if (
  // Clock for the AXI4 transfer interface.
  input logic aclk
);
  // AXI4 reset, request and response signals.
  logic        aresetn;
  logic [ 3:0] awid;
  logic [31:0] awaddr;
  logic [ 7:0] awlen;
  logic [ 2:0] awsize;
  logic [ 1:0] awburst;
  logic        awlock;
  logic [ 3:0] awcache;
  logic [ 2:0] awprot;
  logic [ 3:0] awqos;
  logic [ 3:0] awregion;
  logic        awvalid;
  logic        awready;

  // Write data and byte strobes.
  logic [31:0] wdata;
  logic [ 3:0] wstrb;
  logic        wlast;
  logic        wvalid;
  logic        wready;

  // Write completion channel.
  logic [3:0] bid;
  logic [1:0] bresp;
  logic       bvalid;
  logic       bready;

  // Read request channel.
  logic [ 3:0] arid;
  logic [31:0] araddr;
  logic [ 7:0] arlen;
  logic [ 2:0] arsize;
  logic [ 1:0] arburst;
  logic        arlock;
  logic [ 3:0] arcache;
  logic [ 2:0] arprot;
  logic [ 3:0] arqos;
  logic [ 3:0] arregion;
  logic        arvalid;
  logic        arready;

  // Read response channel.
  logic [ 3:0] rid;
  logic [31:0] rdata;
  logic [ 1:0] rresp;
  logic        rlast;
  logic        rvalid;
  logic        rready;

  // Initialize request lines and deassert reset after the startup interval.
  task automatic reset_bus;
    aresetn  = 1'b0;
    awid     = 4'd0;
    awaddr   = 32'h0;
    awlen    = 8'd0;
    awsize   = AXI_BURST_SIZE_WORD;
    awburst  = AXI_BURST_TYPE_INCR;
    awlock   = 1'b0;
    awcache  = 4'd0;
    awprot   = AXI_PROTECTION_NORMAL;
    awqos    = 4'd0;
    awregion = 4'd0;
    awvalid  = 1'b0;
    wdata    = 32'h0;
    wstrb    = 4'h0;
    wlast    = 1'b0;
    wvalid   = 1'b0;
    bready   = 1'b0;
    arid     = 4'd0;
    araddr   = 32'h0;
    arlen    = 8'd0;
    arsize   = AXI_BURST_SIZE_WORD;
    arburst  = AXI_BURST_TYPE_INCR;
    arlock   = 1'b0;
    arcache  = 4'd0;
    arprot   = AXI_PROTECTION_NORMAL;
    arqos    = 4'd0;
    arregion = 4'd0;
    arvalid  = 1'b0;
    rready   = 1'b0;
    repeat (2) @(negedge aclk);
    aresetn = 1'b1;
    @(negedge aclk);
  endtask

  // Send a write, including byte strobes, and check its response.
  task automatic write_word(input logic [3:0] id,  // AXI transaction identifier.
                            input logic [31:0] address,  // Transfer address.
                            input logic [31:0] value,  // Data word for this access.
                            input logic [3:0] strobe,  // Byte lane mask.
                            input logic [1:0] expected_resp);  // Expected completion code.
    // Elapsed cycles and handshake completion state.
    int cycles;
    bit done;

    // AW channel
    @(negedge aclk);
    awid    = id;
    awaddr  = address;
    awlen   = 8'd0;
    awsize  = AXI_BURST_SIZE_WORD;
    awburst = AXI_BURST_TYPE_INCR;
    awvalid = 1'b1;
    done    = 1'b0;
    for (cycles = 0; cycles < 16 && !done; cycles = cycles + 1) begin
      @(posedge aclk);
      if (awready === 1'b1) done = 1'b1;
    end
    if (!done) $fatal(1, "AXI4 AW handshake timeout at %h", address);

    // W channel
    @(negedge aclk);
    awvalid = 1'b0;
    wdata   = value;
    wstrb   = strobe;
    wlast   = 1'b1;
    wvalid  = 1'b1;
    done    = 1'b0;
    for (cycles = 0; cycles < 16 && !done; cycles = cycles + 1) begin
      @(posedge aclk);
      if (wready === 1'b1) done = 1'b1;
    end
    if (!done) $fatal(1, "AXI4 W handshake timeout at %h", address);

    // B channel
    @(negedge aclk);
    wvalid = 1'b0;
    wlast  = 1'b0;
    bready = 1'b1;
    done   = 1'b0;
    for (cycles = 0; cycles < 16 && !done; cycles = cycles + 1) begin
      @(posedge aclk);
      if (bvalid === 1'b1) begin
        done = 1'b1;
        if (bid !== id || bresp !== expected_resp)
          $fatal(1, "AXI4 B mismatch at %h: bid=%h bresp=%b", address, bid, bresp);
      end
    end
    if (!done) $fatal(1, "AXI4 B handshake timeout at %h", address);
    @(negedge aclk);
    bready = 1'b0;
  endtask

  // Read one word and check the returned data and status.
  task automatic read_word(input logic [3:0] id,  // AXI transaction identifier.
                           input logic [31:0] address,  // Transfer address.
                           input logic [31:0] expected,  // Expected read data.
                           input logic [1:0] expected_resp);  // Expected completion code.
    // Elapsed cycles and handshake completion state.
    int cycles;
    bit done;

    // AR channel
    @(negedge aclk);
    arid    = id;
    araddr  = address;
    arlen   = 8'd0;
    arsize  = AXI_BURST_SIZE_WORD;
    arburst = AXI_BURST_TYPE_INCR;
    arvalid = 1'b1;
    done    = 1'b0;
    for (cycles = 0; cycles < 16 && !done; cycles = cycles + 1) begin
      @(posedge aclk);
      if (arready === 1'b1) done = 1'b1;
    end
    if (!done) $fatal(1, "AXI4 AR handshake timeout at %h", address);

    // R channel
    @(negedge aclk);
    arvalid = 1'b0;
    rready  = 1'b1;
    done    = 1'b0;
    for (cycles = 0; cycles < 16 && !done; cycles = cycles + 1) begin
      @(posedge aclk);
      if (rvalid === 1'b1) begin
        done = 1'b1;
        if (rid !== id || rlast !== 1'b1 || rresp !== expected_resp ||
            (expected_resp == AXI_RESPONSE_OKAY && rdata !== expected))
          $fatal(
            1,
            "AXI4 R mismatch at %h: rid=%h rdata=%h rresp=%b rlast=%b expected=%h",
            address,
            rid,
            rdata,
            rresp,
            rlast,
            expected
          );
      end
    end
    if (!done) $fatal(1, "AXI4 R handshake timeout at %h", address);
    @(negedge aclk);
    rready = 1'b0;
  endtask

  // Exercise a two-beat AXI burst.
  task automatic test_burst_2beats;
    // Burst position and elapsed cycles.
    int beat;
    int cycles;
    bit done;

    // 2-beat INCR write at 0x10 and 0x14
    @(negedge aclk);
    awid    = 4'd3;
    awaddr  = 32'h0000_0010;
    awlen   = 8'd1;
    awburst = AXI_BURST_TYPE_INCR;
    awvalid = 1'b1;
    @(posedge aclk);
    @(negedge aclk);
    awvalid = 1'b0;

    for (beat = 0; beat < 2; beat = beat + 1) begin
      wdata  = (beat == 0) ? 32'hdead_0001 : 32'hcafe_0002;
      wstrb  = 4'b1111;
      wlast  = (beat == 1);
      wvalid = 1'b1;
      @(posedge aclk);
      @(negedge aclk);
    end
    wvalid = 1'b0;
    wlast  = 1'b0;
    bready = 1'b1;
    @(posedge aclk);
    if (bvalid !== 1'b1 || bid !== 4'd3 || bresp !== AXI_RESPONSE_OKAY) $fatal(1, "AXI4 burst B response failed");
    @(negedge aclk);
    bready = 1'b0;

    // 2-beat INCR read back
    arid    = 4'd5;
    araddr  = 32'h0000_0010;
    arlen   = 8'd1;
    arburst = AXI_BURST_TYPE_INCR;
    arvalid = 1'b1;
    @(posedge aclk);
    @(negedge aclk);
    arvalid = 1'b0;
    rready  = 1'b1;
    for (beat = 0; beat < 2; beat = beat + 1) begin
      done = 1'b0;
      for (cycles = 0; cycles < 16 && !done; cycles = cycles + 1) begin
        @(posedge aclk);
        if (rvalid === 1'b1) begin
          done = 1'b1;
          if (rid !== 4'd5 || rlast !== (beat == 1) || rdata !== ((beat == 0) ? 32'hdead_0001 : 32'hcafe_0002))
            $fatal(1, "AXI4 burst read beat %0d failed: rdata=%h rlast=%b", beat, rdata, rlast);
        end
      end
      if (!done) $fatal(1, "AXI4 burst read timeout");
    end
    @(negedge aclk);
    rready = 1'b0;
  endtask

  // Reset the bus and exercise the directed access scenarios.
  task automatic run;
    reset_bus();
    write_word(4'd1, 32'h0000_0004, 32'h1234_5678, 4'b1111, AXI_RESPONSE_OKAY);
    write_word(4'd2, 32'h0000_0008, 32'h96a5_5a69, 4'b1111, AXI_RESPONSE_OKAY);
    read_word(4'd1, 32'h0000_0004, 32'h1234_5678, AXI_RESPONSE_OKAY);
    read_word(4'd2, 32'h0000_0008, 32'h96a5_5a69, AXI_RESPONSE_OKAY);
    // Partial strobe writes (verifies lower/upper halfword lanes)
    write_word(4'd4, 32'h0000_0004, 32'h0000_abcd, 4'b0011, AXI_RESPONSE_OKAY);
    read_word(4'd4, 32'h0000_0004, 32'h1234_abcd, AXI_RESPONSE_OKAY);
    write_word(4'd4, 32'h0000_0008, 32'hbeef_0000, 4'b1100, AXI_RESPONSE_OKAY);
    read_word(4'd4, 32'h0000_0008, 32'hbeef_5a69, AXI_RESPONSE_OKAY);
    // Multi-beat INCR burst
    test_burst_2beats();
    // Out-of-range DECERR check
    write_word(4'd7, 32'h0000_0400, 32'h5555_5555, 4'b1111, AXI_RESPONSE_DECODE_ERROR);
    read_word(4'd7, 32'h0000_0400, 32'h0000_0000, AXI_RESPONSE_DECODE_ERROR);
  endtask
endinterface
