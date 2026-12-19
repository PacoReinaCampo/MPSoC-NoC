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
//              Wishbone Bus Interface                                        //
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

module peripheral_noc_wb_verilog (
  // Common and peripheral signals
  input  wire         clk_i,
  input  wire         rst_i,
  output wire         irq,

  // Wishbone slave interface
  input  wire [ 31:0] s_wb_adr,
  input  wire [ 31:0] s_wb_dat_mosi,
  input  wire [  3:0] s_wb_sel,
  input  wire         s_wb_we,
  input  wire         s_wb_cyc,
  input  wire         s_wb_stb,
  output wire [ 31:0] s_wb_dat_miso,
  output wire         s_wb_ack,
  output wire         s_wb_err
);

  peripheral_noc_wb u_peripheral (
    .clk_i                  (clk_i),
    .rst_i                  (rst_i),
    .irq                    (irq),
    .adr_i                  (s_wb_adr),
    .dat_i                  (s_wb_dat_mosi),
    .sel_i                  (s_wb_sel),
    .we_i                   (s_wb_we),
    .cyc_i                  (s_wb_cyc),
    .stb_i                  (s_wb_stb),
    .dat_o                  (s_wb_dat_miso),
    .ack_o                  (s_wb_ack),
    .err_o                  (s_wb_err)
  );

endmodule
