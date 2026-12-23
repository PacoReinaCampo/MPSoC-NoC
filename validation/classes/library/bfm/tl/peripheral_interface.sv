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
//              Classes BFM Bus Interface                                     //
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
endinterface
