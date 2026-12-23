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
//              TileLink TL-UL Bus Interface                                  //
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

import peripheral_tl_pkg::*;

// Bundle TileLink requests and responses for the test environment.
interface peripheral_design_if (
  // Clock for the TileLink transfer interface.
  input logic clk
);
  // TileLink reset, request and response signals.
  logic                       rst_n;
  logic                       a_valid;
  logic                       a_ready;
  logic [                2:0] a_opcode;
  logic [                2:0] a_param;
  logic [  TL_SIZE_WIDTH-1:0] a_size;
  logic [TL_SOURCE_WIDTH-1:0] a_source;
  logic [  TL_ADDR_WIDTH-1:0] a_address;
  logic [  TL_MASK_WIDTH-1:0] a_mask;
  logic [  TL_DATA_WIDTH-1:0] a_data;
  logic                       a_corrupt;

  // TileLink response channel.
  logic                       d_valid;
  logic                       d_ready;
  logic [                2:0] d_opcode;
  logic [                1:0] d_param;
  logic [  TL_SIZE_WIDTH-1:0] d_size;
  logic [TL_SOURCE_WIDTH-1:0] d_source;
  logic                       d_sink;
  logic                       d_denied;
  logic [  TL_DATA_WIDTH-1:0] d_data;
  logic                       d_corrupt;

  // Initialize request lines and deassert reset after the startup interval.
  task automatic reset_bus;
    rst_n     = 1'b0;
    a_valid   = 1'b0;
    a_opcode  = OPCODE_TL_A_GET;
    a_param   = 3'd0;
    a_size    = 2'd2;
    a_source  = 4'd0;
    a_address = 32'h0;
    a_mask    = 4'h0;
    a_data    = 32'h0;
    a_corrupt = 1'b0;
    d_ready   = 1'b0;
    repeat (2) @(negedge clk);
    rst_n = 1'b1;
    @(negedge clk);
  endtask

  // Drive a TileLink request and check the response under backpressure.
  task automatic send_req(input logic [2:0] opcode,  // TileLink request operation.
                          input logic [TL_SOURCE_WIDTH-1:0] src,  // Request source identifier.
                          input logic [TL_ADDR_WIDTH-1:0] addr,  // Target address.
                          input logic [TL_MASK_WIDTH-1:0] mask,  // Active lane mask.
                          input logic [TL_DATA_WIDTH-1:0] data,  // Transfer payload.
                          input logic [TL_DATA_WIDTH-1:0] exp_data,  // Expected read data.
                          input bit exp_denied,  // Expected denial flag.
                          input int d_stall);  // Cycles to withhold response readiness.
    // Elapsed cycles and handshake completion state.
    int         cycles;
    bit         done;
    logic [2:0] exp_d_op;

    exp_d_op = (opcode == OPCODE_TL_A_GET) ? OPCODE_TL_D_ACCESS_ACK_DATA : OPCODE_TL_D_ACCESS_ACK;

    // Channel A request
    @(negedge clk);
    a_valid   = 1'b1;
    a_opcode  = opcode;
    a_param   = 3'd0;
    a_size    = 2'd2;
    a_source  = src;
    a_address = addr;
    a_mask    = mask;
    a_data    = data;
    a_corrupt = 1'b0;
    d_ready   = 1'b0;

    done = 1'b0;
    for (cycles = 0; cycles < 16 && !done; cycles = cycles + 1) begin
      @(posedge clk);
      if (a_ready === 1'b1) done = 1'b1;
    end
    if (!done) $fatal(1, "TileLink Channel A timeout at %h", addr);

    @(negedge clk);
    a_valid = 1'b0;

    // Optional Channel D backpressure
    if (d_stall > 0) begin
      for (cycles = 0; cycles < d_stall; cycles = cycles + 1) begin
        @(posedge clk);
        if (d_valid !== 1'b1) $fatal(1, "TileLink d_valid dropped during stall at %h", addr);
      end
      @(negedge clk);
    end
    d_ready = 1'b1;

    done = 1'b0;
    for (cycles = 0; cycles < 16 && !done; cycles = cycles + 1) begin
      @(posedge clk);
      if (d_valid === 1'b1) begin
        done = 1'b1;
        if (d_opcode !== exp_d_op || d_source !== src || d_denied !== exp_denied ||
            (opcode == OPCODE_TL_A_GET && !exp_denied && d_data !== exp_data))
          $fatal(
            1,
            "TileLink Channel D mismatch at %h: op=%0d src=%0d denied=%b data=%h exp=%h",
            addr,
            d_opcode,
            d_source,
            d_denied,
            d_data,
            exp_data
          );
      end
    end
    if (!done) $fatal(1, "TileLink Channel D timeout at %h", addr);
    @(negedge clk);
    d_ready = 1'b0;
  endtask

  // Reset the bus and exercise the directed access scenarios.
  task automatic run;
    reset_bus();
    send_req(OPCODE_TL_A_PUT_FULL_DATA, 4'd1, 32'h0000_0004, 4'b1111, 32'h1234_5678, 32'h0, 1'b0, 0);
    send_req(OPCODE_TL_A_PUT_FULL_DATA, 4'd2, 32'h0000_0008, 4'b1111, 32'h96a5_5a69, 32'h0, 1'b0, 0);
    send_req(OPCODE_TL_A_GET, 4'd3, 32'h0000_0004, 4'b1111, 32'h0, 32'h1234_5678, 1'b0, 0);
    send_req(OPCODE_TL_A_GET, 4'd4, 32'h0000_0008, 4'b1111, 32'h0, 32'h96a5_5a69, 1'b0, 2);
    // Partial data write + readback
    send_req(OPCODE_TL_A_PUT_PARTIAL_DATA, 4'd5, 32'h0000_0004, 4'b1010, 32'haa00_bb00, 32'h0, 1'b0, 0);
    send_req(OPCODE_TL_A_GET, 4'd6, 32'h0000_0004, 4'b1111, 32'h0, 32'haa34_bb78, 1'b0, 0);
    // Out-of-range denied check
    send_req(OPCODE_TL_A_GET, 4'd7, 32'h0000_0400, 4'b1111, 32'h0, 32'h0, 1'b1, 0);
  endtask
endinterface
