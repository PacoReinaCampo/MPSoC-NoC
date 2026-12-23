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
//              UVM BFM Testbench                                             //
//              AMBA4 APB4 Bus Interface                                      //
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

`include "uvm_macros.svh"
import uvm_pkg::*;

`include "peripheral_model.sv"

// Run the APB tests with the UVM environment.
module peripheral_uvm_tb;
  // Simulation clock for the transfer interface.
  bit pclk;

  // Toggle the test clock every five simulation time units.
  always #5 begin : p_clock
    pclk = ~pclk;
  end

  // Share the interface between stimulus and the design.
  peripheral_design_if u_vif (pclk);

  // Connect the target to the APB interface.
  peripheral_design u_dut (
    .pclk   (u_vif.pclk),
    .presetn(u_vif.presetn),
    .paddr  (u_vif.paddr),
    .pprot  (u_vif.pprot),
    .psel   (u_vif.psel),
    .penable(u_vif.penable),
    .pwrite (u_vif.pwrite),
    .pwdata (u_vif.pwdata),
    .pstrb  (u_vif.pstrb),
    .pready (u_vif.pready),
    .prdata (u_vif.prdata),
    .pslverr(u_vif.pslverr)
  );

  // Publish the interface handle and start the UVM test.
  initial begin : p_run_uvm
    uvm_config_db#(virtual peripheral_design_if)::set(uvm_root::get(), "*", "vif", u_vif);
    $dumpfile("dump.vcd");
    $dumpvars(0, peripheral_uvm_tb);
    run_test("peripheral_uvm_test");
  end
endmodule
