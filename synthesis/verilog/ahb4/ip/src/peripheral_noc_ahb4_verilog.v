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
//              AHB4 Bus Interface                                            //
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

module peripheral_noc_ahb4_verilog (
  // Common and peripheral signals
  input  wire         hclk,
  input  wire         hresetn,
  output wire         irq,

  // AHB4 slave interface
  input  wire         s_ahb4_hsel,
  input  wire [ 31:0] s_ahb4_haddr,
  input  wire [  1:0] s_ahb4_htrans,
  input  wire         s_ahb4_hwrite,
  input  wire [  2:0] s_ahb4_hsize,
  input  wire [  2:0] s_ahb4_hburst,
  input  wire [  3:0] s_ahb4_hprot,
  input  wire         s_ahb4_hmastlock,
  input  wire [ 31:0] s_ahb4_hwdata,
  input  wire         s_ahb4_hready,
  output wire [ 31:0] s_ahb4_hrdata,
  output wire         s_ahb4_hreadyout,
  output wire         s_ahb4_hresp
);

  peripheral_noc_ahb4 u_peripheral (
    .hclk                   (hclk),
    .hresetn                (hresetn),
    .irq                    (irq),
    .hsel                   (s_ahb4_hsel),
    .haddr                  (s_ahb4_haddr),
    .htrans                 (s_ahb4_htrans),
    .hwrite                 (s_ahb4_hwrite),
    .hsize                  (s_ahb4_hsize),
    .hburst                 (s_ahb4_hburst),
    .hprot                  (s_ahb4_hprot),
    .hmastlock              (s_ahb4_hmastlock),
    .hwdata                 (s_ahb4_hwdata),
    .hready                 (s_ahb4_hready),
    .hrdata                 (s_ahb4_hrdata),
    .hreadyout              (s_ahb4_hreadyout),
    .hresp                  (s_ahb4_hresp)
  );

endmodule
