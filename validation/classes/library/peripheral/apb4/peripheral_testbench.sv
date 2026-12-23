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
//              Classes PERIPHERAL Testbench                                  //
//              AMBA4 APB4 Bus Interface                                      //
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

`include "peripheral_model.sv"

import peripheral_apb4_pkg::*;

// Run the APB tests with class-based stimulus.
module peripheral_tb;
  // Simulation clock for the transfer interface.
  bit pclk;

  // Toggle the test clock every five simulation time units.
  always #5 begin : p_clock
    pclk = ~pclk;
  end

  // Share the interface between stimulus and the design.
  peripheral_design_if u_vif (pclk);

  // Connect the APB bus and interrupt signals.
  peripheral_design #(
    .DIMENSIONS(2),
    .MESH_X    (2),
    .MESH_Y    (2)
  ) u_dut (
    .pclk   (u_vif.pclk),
    .presetn(u_vif.presetn),
    .irq    (u_vif.irq),
    .psel   (u_vif.psel),
    .penable(u_vif.penable),
    .paddr  (u_vif.paddr),
    .pwrite (u_vif.pwrite),
    .pprot  (u_vif.pprot),
    .pwdata (u_vif.pwdata),
    .pstrb  (u_vif.pstrb),
    .prdata (u_vif.prdata),
    .pready (u_vif.pready),
    .pslverr(u_vif.pslverr)
  );

  // Drive the interface from the class-based test.
  peripheral_test u_test (u_vif);

  // Record waveforms from the testbench hierarchy.
  initial begin : p_capture_waveforms
    $dumpfile("dump.vcd");
    $dumpvars(0, peripheral_tb);
  end
endmodule
