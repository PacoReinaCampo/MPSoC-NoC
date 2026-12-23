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
//              WishBone B4 Bus Interface                                     //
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

import peripheral_wb_pkg::*;

// Bundle Wishbone requests and responses for the test environment.
interface peripheral_design_if (
  // Clock for the Wishbone transfer interface.
  input logic wb_clk_i
);
  // Wishbone reset, request and response signals.
  logic                     wb_rst_i;
  logic [WB_ADDR_WIDTH-1:0] wb_adr_i;
  logic [WB_DATA_WIDTH-1:0] wb_dat_i;
  logic [ WB_SEL_WIDTH-1:0] wb_sel_i;
  logic                     wb_we_i;
  logic                     wb_cyc_i;
  logic                     wb_stb_i;
  logic [              2:0] wb_cti_i;
  logic [              1:0] wb_bte_i;
  logic [WB_DATA_WIDTH-1:0] wb_dat_o;
  logic                     wb_ack_o;
  logic                     wb_err_o;
  logic                     wb_rty_o;

  // Initialize request lines and deassert reset after the startup interval.
  task automatic reset_bus;
    wb_rst_i = 1'b1;
    wb_adr_i = '0;
    wb_dat_i = '0;
    wb_sel_i = '0;
    wb_we_i  = READ;
    wb_cyc_i = 1'b0;
    wb_stb_i = 1'b0;
    wb_cti_i = CTI_CLASSIC;
    wb_bte_i = BTE_LINEAR;
    repeat (2) @(negedge wb_clk_i);
    wb_rst_i = 1'b0;
    @(negedge wb_clk_i);
  endtask

  // Issue a Wishbone access and check its termination.
  task automatic wb_access(input logic [WB_ADDR_WIDTH-1:0] addr,  // Target address.
                           input logic [WB_DATA_WIDTH-1:0] value,  // Data word for this access.
                           input logic [WB_SEL_WIDTH-1:0] sel,  // Byte lane selection.
                           input logic we,  // Write direction flag.
                           input bit expect_err);  // Expected error flag.
    // Elapsed cycles and handshake completion state.
    int cycles;
    bit done;

    @(negedge wb_clk_i);
    wb_adr_i = addr;
    wb_dat_i = value;
    wb_sel_i = sel;
    wb_we_i  = we;
    wb_cyc_i = 1'b1;
    wb_stb_i = 1'b1;
    wb_cti_i = CTI_CLASSIC;
    wb_bte_i = BTE_LINEAR;

    done = 1'b0;
    for (cycles = 0; cycles < 16 && !done; cycles = cycles + 1) begin
      @(posedge wb_clk_i);
      #1;
      if (wb_ack_o === 1'b1 || wb_err_o === 1'b1) begin
        done = 1'b1;
        if (expect_err) begin
          if (wb_err_o !== 1'b1 || wb_ack_o !== 1'b0)
            $fatal(1, "WB expected err at %h, got ack=%b err=%b", addr, wb_ack_o, wb_err_o);
        end else begin
          if (wb_ack_o !== 1'b1 || wb_err_o !== 1'b0)
            $fatal(1, "WB expected ack at %h, got ack=%b err=%b", addr, wb_ack_o, wb_err_o);
          if (we == READ && wb_dat_o !== value)
            $fatal(1, "WB read at %h returned %h, expected %h", addr, wb_dat_o, value);
        end
      end
    end
    if (!done) $fatal(1, "WB timeout at %h", addr);

    @(negedge wb_clk_i);
    wb_cyc_i = 1'b0;
    wb_stb_i = 1'b0;
    @(posedge wb_clk_i);
  endtask

  // Reset the bus and exercise the directed access scenarios.
  task automatic run;
    reset_bus();
    wb_access(32'h0000_0004, 32'h1234_5678, 4'b1111, WRITE, 1'b0);
    wb_access(32'h0000_0008, 32'h96a5_5a69, 4'b1111, WRITE, 1'b0);
    wb_access(32'h0000_0004, 32'h1234_5678, 4'b1111, READ, 1'b0);
    wb_access(32'h0000_0008, 32'h96a5_5a69, 4'b1111, READ, 1'b0);
    // Partial byte-select write
    wb_access(32'h0000_0004, 32'h00de_ad00, 4'b0110, WRITE, 1'b0);
    wb_access(32'h0000_0004, 32'h12de_ad78, 4'b1111, READ, 1'b0);
    // Out-of-range error check
    wb_access(32'h0000_0400, 32'h0000_0000, 4'b1111, READ, 1'b1);
  endtask
endinterface
