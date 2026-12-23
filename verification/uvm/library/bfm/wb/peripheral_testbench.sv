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
//              WishBone B4 Bus Interface                                     //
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

// Run the Wishbone tests with the UVM environment.
module peripheral_uvm_tb;
  // Simulation clock for the transfer interface.
  bit wb_clk_i;

  // Toggle the test clock every five simulation time units.
  always #5 begin : p_clock
    wb_clk_i = ~wb_clk_i;
  end

  // Share the interface between stimulus and the design.
  peripheral_design_if u_vif (wb_clk_i);

  // Connect the target to the Wishbone interface.
  peripheral_design u_dut (
    .wb_clk_i(u_vif.wb_clk_i),
    .wb_rst_i(u_vif.wb_rst_i),
    .wb_adr_i(u_vif.wb_adr_i),
    .wb_dat_i(u_vif.wb_dat_i),
    .wb_sel_i(u_vif.wb_sel_i),
    .wb_we_i (u_vif.wb_we_i),
    .wb_cyc_i(u_vif.wb_cyc_i),
    .wb_stb_i(u_vif.wb_stb_i),
    .wb_cti_i(u_vif.wb_cti_i),
    .wb_bte_i(u_vif.wb_bte_i),
    .wb_dat_o(u_vif.wb_dat_o),
    .wb_ack_o(u_vif.wb_ack_o),
    .wb_err_o(u_vif.wb_err_o),
    .wb_rty_o(u_vif.wb_rty_o)
  );

  // Publish the interface handle and start the UVM test.
  initial begin : p_run_uvm
    uvm_config_db#(virtual peripheral_design_if)::set(uvm_root::get(), "*", "vif", u_vif);
    $dumpfile("dump.vcd");
    $dumpvars(0, peripheral_uvm_tb);
    run_test("peripheral_uvm_test");
  end
endmodule
