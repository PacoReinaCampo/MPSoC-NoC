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
//              AMBA4 APB4 Bus Interface                                      //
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

import peripheral_apb4_pkg::*;

// Bundle APB requests and responses for the test environment.
interface peripheral_design_if (
  // Clock for the APB transfer interface.
  input logic pclk
);
  // APB reset, request and response signals.
  logic                  presetn;
  logic [PADDR_SIZE-1:0] paddr;
  logic [           2:0] pprot;
  logic                  psel;
  logic                  penable;
  logic                  pwrite;
  logic [PDATA_SIZE-1:0] pwdata;
  logic [PSTRB_SIZE-1:0] pstrb;
  logic                  pready;
  logic [PDATA_SIZE-1:0] prdata;
  logic                  pslverr;

  // Initialize request lines and deassert reset after the startup interval.
  task automatic reset_bus;
    presetn = 1'b0;
    paddr   = '0;
    pprot   = PPROT_NORMAL;
    psel    = 1'b0;
    penable = 1'b0;
    pwrite  = 1'b0;
    pwdata  = '0;
    pstrb   = '0;
    repeat (2) @(negedge pclk);
    presetn = 1'b1;
    @(negedge pclk);
  endtask

  // Perform a word access and check the returned status.
  task automatic access_word(input logic [PADDR_SIZE-1:0] address,  // Transfer address.
                             input logic [PDATA_SIZE-1:0] value,  // Data word for this access.
                             input logic [PSTRB_SIZE-1:0] strobe,  // Byte lane mask.
                             input bit write_word,  // Select a write access.
                             input bit expect_err);  // Expected error flag.
    // Elapsed cycles and handshake completion state.
    int cycles;
    bit responded;

    // SETUP phase
    @(negedge pclk);
    paddr   = address;
    pprot   = PPROT_NORMAL;
    pwrite  = write_word;
    pstrb   = write_word ? strobe : '0;
    pwdata  = value;
    psel    = 1'b1;
    penable = 1'b0;

    // ACCESS phase
    @(negedge pclk);
    penable   = 1'b1;
    responded = 1'b0;
    for (cycles = 0; cycles < 16 && !responded; cycles = cycles + 1) begin
      @(posedge pclk);
      if (pready === 1'b1) begin
        responded = 1'b1;
        if (pslverr !== expect_err)
          $fatal(1, "APB4 pslverr mismatch at %h: got %b expected %b", address, pslverr, expect_err);
        if (!write_word && !expect_err && prdata !== value)
          $fatal(1, "APB4 read at %h returned %h, expected %h", address, prdata, value);
      end
    end
    if (!responded) $fatal(1, "APB4 access at %h timed out", address);

    @(negedge pclk);
    psel    = 1'b0;
    penable = 1'b0;
    @(posedge pclk);
  endtask

  // Reset the bus and exercise the directed access scenarios.
  task automatic run;
    reset_bus();
    access_word(32'h0000_0004, 32'h1234_5678, 4'b1111, 1'b1, 1'b0);
    access_word(32'h0000_0008, 32'h96a5_5a69, 4'b1111, 1'b1, 1'b0);
    access_word(32'h0000_0004, 32'h1234_5678, 4'b0000, 1'b0, 1'b0);
    access_word(32'h0000_0008, 32'h96a5_5a69, 4'b0000, 1'b0, 1'b0);
    // Partial byte-strobe write
    access_word(32'h0000_0004, 32'h00ff_00aa, 4'b0101, 1'b1, 1'b0);
    access_word(32'h0000_0004, 32'h12ff_56aa, 4'b0000, 1'b0, 1'b0);
    // Out-of-range error check
    access_word(32'h0000_0400, 32'h0000_0000, 4'b0000, 1'b0, 1'b1);
  endtask
endinterface
