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
//              Tasks BFM Design Template                                     //
//              openMSP430 BackBone Bus Interface                             //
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

import peripheral_bb_pkg::*;

// openMSP430-compatible 16-bit BackBone peripheral template (ref: template_periph_16b.v)
module peripheral_design #(
  // Register window base address.
  parameter [14:0] BASE_ADDR = BB_BASE_ADDR
) (
  output logic [BB_DATA_WIDTH-1:0] per_dout,  // Peripheral data output
  input  logic                     mclk,      // Main system clock
  input  logic [BB_ADDR_WIDTH-1:0] per_addr,  // Peripheral address (14-bit word address)
  input  logic [BB_DATA_WIDTH-1:0] per_din,   // Peripheral data input
  input  logic                     per_en,    // Peripheral enable (high active)
  input  logic [  BB_WE_WIDTH-1:0] per_we,    // Peripheral write enable (high active, byte strobes)
  input  logic                     puc_rst    // Main system reset (high active)
);

  //============================================================================
  // 1) REGISTER DECODER (4 x 16-bit registers at BASE_ADDR .. BASE_ADDR + 6)
  //============================================================================
  // Decode register selection and per-byte write enables.
  wire       reg_sel = per_en & (per_addr[BB_ADDR_WIDTH-1:2] == BASE_ADDR[14:3]);
  wire [1:0] reg_idx = per_addr[1:0];
  wire [3:0] reg_dec = (4'b0001 << reg_idx) & {4{reg_sel}};

  // Distinguish reads from independent byte writes.
  wire       reg_read = ~(|per_we);
  wire [3:0] reg_lo_wr = reg_dec & {4{per_we[0]}};
  wire [3:0] reg_hi_wr = reg_dec & {4{per_we[1]}};
  wire [3:0] reg_rd = reg_dec & {4{reg_read}};

  //============================================================================
  // 2) REGISTERS (CNTRL1..CNTRL4)
  //============================================================================
  // Four independently writable 16-bit registers.
  logic [15:0] cntrl1;
  logic [15:0] cntrl2;
  logic [15:0] cntrl3;
  logic [15:0] cntrl4;

  // Update selected bytes on the rising edge with active-high asynchronous reset.
  always @(posedge mclk or posedge puc_rst) begin : p_bus_response
    if (puc_rst) begin
      cntrl1 <= 16'h0000;
      cntrl2 <= 16'h0000;
      cntrl3 <= 16'h0000;
      cntrl4 <= 16'h0000;
    end else begin
      if (reg_lo_wr[0]) cntrl1[7:0] <= per_din[7:0];
      if (reg_hi_wr[0]) cntrl1[15:8] <= per_din[15:8];
      if (reg_lo_wr[1]) cntrl2[7:0] <= per_din[7:0];
      if (reg_hi_wr[1]) cntrl2[15:8] <= per_din[15:8];
      if (reg_lo_wr[2]) cntrl3[7:0] <= per_din[7:0];
      if (reg_hi_wr[2]) cntrl3[15:8] <= per_din[15:8];
      if (reg_lo_wr[3]) cntrl4[7:0] <= per_din[7:0];
      if (reg_hi_wr[3]) cntrl4[15:8] <= per_din[15:8];
    end
  end

  //============================================================================
  // 3) DATA OUTPUT GENERATION (OR-bus compatible: 0x0000 when unselected/write)
  //============================================================================
  assign per_dout = (cntrl1 & {16{reg_rd[0]}}) | (cntrl2 & {16{reg_rd[1]}}) | (cntrl3 & {16{reg_rd[2]}}) |
    (cntrl4 & {16{reg_rd[3]}});

endmodule
