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
//              AMBA4 AHB-Lite Bus Interface                                  //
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

import peripheral_ahb4_pkg::*;

// Run the AHB-Lite tests with class-based stimulus.
module peripheral_tb;
  // Simulation clock for the transfer interface.
  bit hclk;

  // Toggle the test clock every five simulation time units.
  always #5 begin : p_clock
    hclk = ~hclk;
  end

  // Share the interface between stimulus and the design.
  peripheral_design_if u_vif (hclk);

  // Connect the AHB-Lite bus and interrupt signals.
  peripheral_design #(
    .DIMENSIONS(2),
    .MESH_X    (2),
    .MESH_Y    (2)
  ) u_dut (
    .hclk     (u_vif.hclk),
    .hresetn  (u_vif.hresetn),
    .irq      (u_vif.irq),
    .hsel     (u_vif.hsel),
    .haddr    (u_vif.haddr),
    .htrans   (u_vif.htrans),
    .hwrite   (u_vif.hwrite),
    .hsize    (u_vif.hsize),
    .hburst   (u_vif.hburst),
    .hprot    (u_vif.hprot),
    .hmastlock(u_vif.hmastlock),
    .hwdata   (u_vif.hwdata),
    .hready   (u_vif.hready),
    .hrdata   (u_vif.hrdata),
    .hreadyout(u_vif.hreadyout),
    .hresp    (u_vif.hresp)
  );

  // Drive the interface from the class-based test.
  peripheral_test u_test (u_vif);

  // Record waveforms from the testbench hierarchy.
  initial begin : p_capture_waveforms
    $dumpfile("dump.vcd");
    $dumpvars(0, peripheral_tb);
  end
endmodule
