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
//              AMBA4 AXI4 Bus Interface                                      //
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
  bit aclk;

  always #5 aclk = ~aclk;

  peripheral_design_if vif (aclk);

  peripheral_design #(
    .DIMENSIONS(2),
    .MESH_X    (2),
    .MESH_Y    (2)
  ) dut (
    .aclk    (vif.aclk),
    .aresetn (vif.aresetn),
    .irq     (vif.irq),
    .awid    (vif.awid),
    .awaddr  (vif.awaddr),
    .awlen   (vif.awlen),
    .awsize  (vif.awsize),
    .awburst (vif.awburst),
    .awlock  (vif.awlock),
    .awcache (vif.awcache),
    .awprot  (vif.awprot),
    .awqos   (vif.awqos),
    .awregion(vif.awregion),
    .awvalid (vif.awvalid),
    .awready (vif.awready),
    .wdata   (vif.wdata),
    .wstrb   (vif.wstrb),
    .wlast   (vif.wlast),
    .wvalid  (vif.wvalid),
    .wready  (vif.wready),
    .bid     (vif.bid),
    .bresp   (vif.bresp),
    .bvalid  (vif.bvalid),
    .bready  (vif.bready),
    .arid    (vif.arid),
    .araddr  (vif.araddr),
    .arlen   (vif.arlen),
    .arsize  (vif.arsize),
    .arburst (vif.arburst),
    .arlock  (vif.arlock),
    .arcache (vif.arcache),
    .arprot  (vif.arprot),
    .arqos   (vif.arqos),
    .arregion(vif.arregion),
    .arvalid (vif.arvalid),
    .arready (vif.arready),
    .rid     (vif.rid),
    .rdata   (vif.rdata),
    .rresp   (vif.rresp),
    .rlast   (vif.rlast),
    .rvalid  (vif.rvalid),
    .rready  (vif.rready)
  );

  initial begin
    uvm_config_db#(virtual peripheral_design_if)::set(uvm_root::get(), "*", "vif", vif);
    $dumpfile("dump.vcd");
    $dumpvars(0, peripheral_uvm_testbench);
    run_test("peripheral_uvm_test");
  end
endmodule
