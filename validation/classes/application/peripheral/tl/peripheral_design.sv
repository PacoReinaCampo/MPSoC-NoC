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
//              Classes PERIPHERAL Design Wrapper                             //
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

import peripheral_tl_pkg::*;

// Connect the TileLink test interface to the NoC peripheral.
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
  parameter int          SOURCE_WIDTH    = 4,
  parameter logic [31:0] BASE_ADDR       = 32'h0000_0000
) (
  // TileLink transfer and control signals.
  input  logic                    clk,
  input  logic                    rst,
  output logic                    irq,
  input  logic                    a_valid,
  output logic                    a_ready,
  input  logic [             2:0] a_opcode,
  input  logic [             2:0] a_param,
  input  logic [             2:0] a_size,
  input  logic [SOURCE_WIDTH-1:0] a_source,
  input  logic [            31:0] a_address,
  input  logic [             3:0] a_mask,
  input  logic [            31:0] a_data,
  input  logic                    a_corrupt,
  output logic                    d_valid,
  input  logic                    d_ready,
  output logic [             2:0] d_opcode,
  output logic [             1:0] d_param,
  output logic [             2:0] d_size,
  output logic [SOURCE_WIDTH-1:0] d_source,
  output logic                    d_sink,
  output logic                    d_denied,
  output logic [            31:0] d_data,
  output logic                    d_corrupt
);

  // Connect the TileLink bus and interrupt signals.
  peripheral_noc_tl #(
    .DIMENSIONS     (DIMENSIONS),
    .MESH_X         (MESH_X),
    .MESH_Y         (MESH_Y),
    .MESH_Z         (MESH_Z),
    .MESH_T         (MESH_T),
    .CHANNELS       (CHANNELS),
    .BUFFER_SIZE_IN (BUFFER_SIZE_IN),
    .BUFFER_SIZE_OUT(BUFFER_SIZE_OUT),
    .SOURCE_WIDTH   (SOURCE_WIDTH),
    .BASE_ADDR      (BASE_ADDR)
  ) u_noc (
    .clk      (clk),
    .rst      (rst),
    .irq      (irq),
    .a_valid  (a_valid),
    .a_ready  (a_ready),
    .a_opcode (a_opcode),
    .a_param  (a_param),
    .a_size   (a_size),
    .a_source (a_source),
    .a_address(a_address),
    .a_mask   (a_mask),
    .a_data   (a_data),
    .a_corrupt(a_corrupt),
    .d_valid  (d_valid),
    .d_ready  (d_ready),
    .d_opcode (d_opcode),
    .d_param  (d_param),
    .d_size   (d_size),
    .d_source (d_source),
    .d_sink   (d_sink),
    .d_denied (d_denied),
    .d_data   (d_data),
    .d_corrupt(d_corrupt)
  );

endmodule
