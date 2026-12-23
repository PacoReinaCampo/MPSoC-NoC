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
//              Classes BFM Testbench                                         //
//              openMSP430 BackBone Bus Interface                             //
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

`include "peripheral_model.sv"

import peripheral_bb_pkg::*;

// Run the BB tests with class-based stimulus.
module peripheral_tb;
  // Simulation clock for the transfer interface.
  bit mclk;

  // Toggle the test clock every five simulation time units.
  always #5 begin : p_clock
    mclk = ~mclk;
  end

  // Share the interface between stimulus and the design.
  peripheral_design_if u_vif (mclk);

  // Connect the 16-bit BB target to the bus interface.
  peripheral_design #(
    .BASE_ADDR(BB_BASE_ADDR)
  ) u_dut (
    .per_dout(u_vif.per_dout),
    .mclk    (u_vif.mclk),
    .per_addr(u_vif.per_addr),
    .per_din (u_vif.per_din),
    .per_en  (u_vif.per_en),
    .per_we  (u_vif.per_we),
    .puc_rst (u_vif.puc_rst)
  );

  // Drive the interface from the class-based test.
  peripheral_test u_test (u_vif);

  // Record waveforms from the testbench hierarchy.
  initial begin : p_capture_waveforms
    $dumpfile("dump.vcd");
    $dumpvars(0, peripheral_tb);
  end
endmodule
