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

`timescale 1ns/1ps

module peripheral_uvm_bench;
  import uvm_pkg::*;
  import peripheral_noc_uvm_interface_pkg::*;
  import peripheral_noc_uvm_pkg::*;

  peripheral_noc_interface vif ();
  peripheral_design design_dut (
    .clk(vif.clk),
    .rst(vif.rst),
    .network(vif.network),
    .in_flit(vif.in_flit),
    .in_last(vif.in_last),
    .in_valid(vif.in_valid),
    .in_ready(vif.in_ready),
    .out_flit(vif.out_flit),
    .out_last(vif.out_last),
    .out_valid(vif.out_valid),
    .out_ready(vif.out_ready)
  );

  initial begin
    uvm_object_wrapper test_type;
    peripheral_uvm_virtual_interface transport;

    transport = vif;
    test_type = peripheral_uvm_test::get_type();
    uvm_config_db#(peripheral_uvm_virtual_interface)::set(null, "uvm_test_top.environment.agent.driver", "vif", transport);
    run_test(test_type.get_type_name());
  end
endmodule
