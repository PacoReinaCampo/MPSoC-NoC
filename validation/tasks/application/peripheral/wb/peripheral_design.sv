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
//              Tasks PERIPHERAL Design Wrapper                               //
//              Wishbone B4 Bus Interface                                     //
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

import peripheral_wb_pkg::*;

// Connect the Wishbone test interface to the NoC peripheral.
module peripheral_design #(
  // Mesh geometry, buffering and address decoding.
  parameter int          DIMENSIONS         = 2,
  parameter int          MESH_X             = 2,
  parameter int          MESH_Y             = 2,
  parameter int          MESH_Z             = 1,
  parameter int          MESH_T             = 1,
  parameter int          CHANNELS           = 1,
  parameter int          BUFFER_SIZE_IN     = 4,
  parameter int          BUFFER_SIZE_OUT    = 4,
  parameter int          WB_WORD_ADDRESSING = 0,
  parameter logic [31:0] BASE_ADDR          = 32'h0000_0000
) (
  // Wishbone transfer and control signals.
  input  logic                     clk_i,
  input  logic                     rst_i,
  output logic                     irq,
  input  logic [WB_ADDR_WIDTH-1:0] adr_i,
  input  logic [WB_DATA_WIDTH-1:0] dat_i,
  input  logic [ WB_SEL_WIDTH-1:0] sel_i,
  input  logic                     we_i,
  input  logic                     cyc_i,
  input  logic                     stb_i,
  output logic [WB_DATA_WIDTH-1:0] dat_o,
  output logic                     ack_o,
  output logic                     err_o
);

  // Connect the Wishbone bus and interrupt signals.
  peripheral_noc_wb #(
    .DIMENSIONS        (DIMENSIONS),
    .MESH_X            (MESH_X),
    .MESH_Y            (MESH_Y),
    .MESH_Z            (MESH_Z),
    .MESH_T            (MESH_T),
    .CHANNELS          (CHANNELS),
    .BUFFER_SIZE_IN    (BUFFER_SIZE_IN),
    .BUFFER_SIZE_OUT   (BUFFER_SIZE_OUT),
    .WB_WORD_ADDRESSING(WB_WORD_ADDRESSING),
    .BASE_ADDR         (BASE_ADDR)
  ) u_noc (
    .clk_i(clk_i),
    .rst_i(rst_i),
    .irq  (irq),
    .adr_i(adr_i),
    .dat_i(dat_i),
    .sel_i(sel_i),
    .we_i (we_i),
    .cyc_i(cyc_i),
    .stb_i(stb_i),
    .dat_o(dat_o),
    .ack_o(ack_o),
    .err_o(err_o)
  );

endmodule
