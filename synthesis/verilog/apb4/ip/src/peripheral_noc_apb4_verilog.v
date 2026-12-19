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
//              Peripheral-NoC for MPSoC                                      //
//              Network on Chip for MPSoC                                     //
//              APB4 Bus Interface                                            //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2018-2026 by the author(s)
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

module peripheral_noc_apb4_verilog (
  // Common and peripheral signals
  input  wire         pclk,
  input  wire         presetn,
  output wire         irq,

  // APB4 slave interface
  input  wire         s_apb4_psel,
  input  wire         s_apb4_penable,
  input  wire [ 31:0] s_apb4_paddr,
  input  wire         s_apb4_pwrite,
  input  wire [  2:0] s_apb4_pprot,
  input  wire [ 31:0] s_apb4_pwdata,
  input  wire [  3:0] s_apb4_pstrb,
  output wire [ 31:0] s_apb4_prdata,
  output wire         s_apb4_pready,
  output wire         s_apb4_pslverr
);

  peripheral_noc_apb4 u_peripheral (
    .pclk                   (pclk),
    .presetn                (presetn),
    .irq                    (irq),
    .psel                   (s_apb4_psel),
    .penable                (s_apb4_penable),
    .paddr                  (s_apb4_paddr),
    .pwrite                 (s_apb4_pwrite),
    .pprot                  (s_apb4_pprot),
    .pwdata                 (s_apb4_pwdata),
    .pstrb                  (s_apb4_pstrb),
    .prdata                 (s_apb4_prdata),
    .pready                 (s_apb4_pready),
    .pslverr                (s_apb4_pslverr)
  );

endmodule
