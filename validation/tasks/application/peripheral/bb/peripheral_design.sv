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
//              BackBone (openMSP430 16-bit) Bus Interface                    //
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

import peripheral_bb_pkg::*;

// Connect the BB test interface to the NoC peripheral.
module peripheral_design #(
  // Mesh geometry, buffering and address decoding.
  parameter int          DIMENSIONS      = 2,
  parameter int          MESH_X          = 2,
  parameter int          MESH_Y          = 2,
  parameter int          MESH_Z          = 1,
  parameter int          MESH_T          = 1,
  parameter int          CHANNELS        = 1,
  parameter int          BUFFER_SIZE_IN  = 4,
  parameter int          BUFFER_SIZE_OUT = 4,
  parameter logic [31:0] BASE_ADDR       = 32'h0000_0180
) (
  // BB transfer and control signals.
  input  logic                     mclk,
  input  logic                     puc_rst,
  output logic                     irq,
  input  logic [BB_ADDR_WIDTH-1:0] per_addr,
  input  logic                     per_en,
  input  logic [  BB_WE_WIDTH-1:0] per_we,
  input  logic [BB_DATA_WIDTH-1:0] per_din,
  output logic [BB_DATA_WIDTH-1:0] per_dout
);

  // Connect the BB bus and interrupt signals.
  peripheral_noc_bb #(
    .DIMENSIONS     (DIMENSIONS),
    .MESH_X         (MESH_X),
    .MESH_Y         (MESH_Y),
    .MESH_Z         (MESH_Z),
    .MESH_T         (MESH_T),
    .CHANNELS       (CHANNELS),
    .BUFFER_SIZE_IN (BUFFER_SIZE_IN),
    .BUFFER_SIZE_OUT(BUFFER_SIZE_OUT),
    .BASE_ADDR      (BASE_ADDR)
  ) u_noc (
    .mclk    (mclk),
    .puc_rst (puc_rst),
    .irq     (irq),
    .per_addr(per_addr),
    .per_en  (per_en),
    .per_we  (per_we),
    .per_din (per_din),
    .per_dout(per_dout)
  );

endmodule
