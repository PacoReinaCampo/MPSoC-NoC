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
//              Peripheral-NTM for MPSoC                                      //
//              Neural Turing Machine for MPSoC                               //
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

`timescale 1ns / 1ps

// Connect the topology tests to the selectable router and mesh fabrics.
module peripheral_uvm_bench;
  import uvm_pkg::*;
  import peripheral_noc_uvm_interface_pkg::*;
  import peripheral_noc_uvm_pkg::*;

  // Share the interface between stimulus and the design.
  peripheral_noc_interface u_vif ();
  // Connect the target to the topology interface.
  peripheral_design u_design_dut (
    .clk      (u_vif.clk),
    .rst      (u_vif.rst),
    .network  (u_vif.network),
    .in_flit  (u_vif.in_flit),
    .in_last  (u_vif.in_last),
    .in_valid (u_vif.in_valid),
    .in_ready (u_vif.in_ready),
    .out_flit (u_vif.out_flit),
    .out_last (u_vif.out_last),
    .out_valid(u_vif.out_valid),
    .out_ready(u_vif.out_ready)
  );

  // Publish the interface handle and start the UVM test.
  initial begin : p_run_uvm
    // Factory registration for the selected test.
    uvm_object_wrapper                 test_type;
    peripheral_uvm_virtual_interface_t transport;

    transport = u_vif;
    test_type = peripheral_uvm_test::get_type();
    uvm_config_db#(peripheral_uvm_virtual_interface_t)::set(null, "uvm_test_top.environment.agent.*", "vif", transport);
    run_test(test_type.get_type_name());
  end
endmodule
