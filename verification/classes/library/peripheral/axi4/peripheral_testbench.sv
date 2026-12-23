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

`include "peripheral_model.sv"

import peripheral_axi4_pkg::*;

// Run the AXI4 tests with class-based stimulus.
module peripheral_tb;
  // Simulation clock for the transfer interface.
  bit aclk;

  // Toggle the test clock every five simulation time units.
  always #5 begin : p_clock
    aclk = ~aclk;
  end

  // Share the interface between stimulus and the design.
  peripheral_design_if u_vif (aclk);

  // Connect the AXI4 bus and interrupt signals.
  peripheral_design #(
    .DIMENSIONS(2),
    .MESH_X    (2),
    .MESH_Y    (2)
  ) u_dut (
    .aclk    (u_vif.aclk),
    .aresetn (u_vif.aresetn),
    .irq     (u_vif.irq),
    .awid    (u_vif.awid),
    .awaddr  (u_vif.awaddr),
    .awlen   (u_vif.awlen),
    .awsize  (u_vif.awsize),
    .awburst (u_vif.awburst),
    .awlock  (u_vif.awlock),
    .awcache (u_vif.awcache),
    .awprot  (u_vif.awprot),
    .awqos   (u_vif.awqos),
    .awregion(u_vif.awregion),
    .awvalid (u_vif.awvalid),
    .awready (u_vif.awready),
    .wdata   (u_vif.wdata),
    .wstrb   (u_vif.wstrb),
    .wlast   (u_vif.wlast),
    .wvalid  (u_vif.wvalid),
    .wready  (u_vif.wready),
    .bid     (u_vif.bid),
    .bresp   (u_vif.bresp),
    .bvalid  (u_vif.bvalid),
    .bready  (u_vif.bready),
    .arid    (u_vif.arid),
    .araddr  (u_vif.araddr),
    .arlen   (u_vif.arlen),
    .arsize  (u_vif.arsize),
    .arburst (u_vif.arburst),
    .arlock  (u_vif.arlock),
    .arcache (u_vif.arcache),
    .arprot  (u_vif.arprot),
    .arqos   (u_vif.arqos),
    .arregion(u_vif.arregion),
    .arvalid (u_vif.arvalid),
    .arready (u_vif.arready),
    .rid     (u_vif.rid),
    .rdata   (u_vif.rdata),
    .rresp   (u_vif.rresp),
    .rlast   (u_vif.rlast),
    .rvalid  (u_vif.rvalid),
    .rready  (u_vif.rready)
  );

  // Drive the interface from the class-based test.
  peripheral_test u_test (u_vif);

  // Record waveforms from the testbench hierarchy.
  initial begin : p_capture_waveforms
    $dumpfile("dump.vcd");
    $dumpvars(0, peripheral_tb);
  end
endmodule
