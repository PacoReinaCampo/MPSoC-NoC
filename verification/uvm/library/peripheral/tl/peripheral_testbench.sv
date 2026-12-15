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
//              TileLink (TL-UL) Bus Interface                                //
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

module peripheral_uvm_testbench;
  bit clk;

  always #5 clk = ~clk;

  peripheral_design_if vif (clk);

  peripheral_design #(
    .DIMENSIONS(2),
    .MESH_X    (2),
    .MESH_Y    (2)
  ) dut (
    .clk      (vif.clk),
    .rst      (vif.rst),
    .irq      (vif.irq),
    .a_valid  (vif.a_valid),
    .a_ready  (vif.a_ready),
    .a_opcode (vif.a_opcode),
    .a_param  (vif.a_param),
    .a_size   (vif.a_size),
    .a_source (vif.a_source),
    .a_address(vif.a_address),
    .a_mask   (vif.a_mask),
    .a_data   (vif.a_data),
    .a_corrupt(vif.a_corrupt),
    .d_valid  (vif.d_valid),
    .d_ready  (vif.d_ready),
    .d_opcode (vif.d_opcode),
    .d_param  (vif.d_param),
    .d_size   (vif.d_size),
    .d_source (vif.d_source),
    .d_sink   (vif.d_sink),
    .d_denied (vif.d_denied),
    .d_data   (vif.d_data),
    .d_corrupt(vif.d_corrupt)
  );

  initial begin
    uvm_config_db#(virtual peripheral_design_if)::set(uvm_root::get(), "*", "vif", vif);
    $dumpfile("dump.vcd");
    $dumpvars(0, peripheral_uvm_testbench);
    run_test("peripheral_uvm_test");
  end
endmodule
