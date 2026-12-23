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
//              Classes PERIPHERAL Design Interface                           //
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

// Bundle TileLink requests and responses for the test environment.
interface peripheral_design_if #(
  // Bus width and target configuration.
  parameter int SOURCE_WIDTH = 4
) (
  // Clock for the TileLink transfer interface.
  input logic clk
);
  // Reset and channel handshake signals.
  logic                    rst;
  logic                    irq;
  logic                    a_valid;
  logic                    a_ready;
  logic [             2:0] a_opcode;
  logic [             2:0] a_param;
  logic [             2:0] a_size;
  logic [SOURCE_WIDTH-1:0] a_source;
  logic [            31:0] a_address;
  logic [             3:0] a_mask;
  logic [            31:0] a_data;
  logic                    a_corrupt;
  logic                    d_valid;
  logic                    d_ready;
  logic [             2:0] d_opcode;
  logic [             1:0] d_param;
  logic [             2:0] d_size;
  logic [SOURCE_WIDTH-1:0] d_source;
  logic                    d_sink;
  logic                    d_denied;
  logic [            31:0] d_data;
  logic                    d_corrupt;
endinterface
