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
//              UVM PERIPHERAL Testbench                                      //
//              Wishbone B4 Bus Interface                                     //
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

`include "uvm_macros.svh"
import uvm_pkg::*;

`include "peripheral_model.sv"

// Run the Wishbone tests with the UVM environment.
module peripheral_uvm_tb;
  // Simulation clock for the transfer interface.
  bit clk_i;

  // Toggle the test clock every five simulation time units.
  always #5 begin : p_clock
    clk_i = ~clk_i;
  end

  // Share the interface between stimulus and the design.
  peripheral_design_if u_vif (clk_i);

  // Connect the Wishbone bus and interrupt signals.
  peripheral_design #(
    .DIMENSIONS(2),
    .MESH_X    (2),
    .MESH_Y    (2)
  ) u_dut (
    .clk_i(u_vif.clk_i),
    .rst_i(u_vif.rst_i),
    .irq  (u_vif.irq),
    .adr_i(u_vif.adr_i),
    .dat_i(u_vif.dat_i),
    .sel_i(u_vif.sel_i),
    .we_i (u_vif.we_i),
    .cyc_i(u_vif.cyc_i),
    .stb_i(u_vif.stb_i),
    .dat_o(u_vif.dat_o),
    .ack_o(u_vif.ack_o),
    .err_o(u_vif.err_o)
  );

  // Publish the interface handle and start the UVM test.
  initial begin : p_run_uvm
    uvm_config_db#(virtual peripheral_design_if)::set(uvm_root::get(), "*", "vif", u_vif);
    $dumpfile("dump.vcd");
    $dumpvars(0, peripheral_uvm_tb);
    run_test("peripheral_uvm_test");
  end
endmodule
