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
//              UVM PERIPHERAL Test                                           //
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

class peripheral_uvm_test extends uvm_test;
  `uvm_component_utils(peripheral_uvm_test)
  virtual peripheral_design_if vif;
  peripheral_uvm_environment   environment;
  peripheral_uvm_sequence      base_sequence;

  function new(string name = "peripheral_uvm_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual peripheral_design_if)::get(this, "", "vif", vif))
      `uvm_fatal(get_type_name(), "Virtual interface not set")
    environment = peripheral_uvm_environment::type_id::create("environment", this);
  endfunction

  task apply_reset();
    vif.aresetn  = 1'b0;
    vif.awid     = '0;
    vif.awaddr   = 32'h0;
    vif.awlen    = 8'h0;
    vif.awsize   = AXI_BURST_SIZE_WORD;
    vif.awburst  = AXI_BURST_TYPE_INCR;
    vif.awlock   = 1'b0;
    vif.awcache  = 4'h0;
    vif.awprot   = AXI_PROTECTION_NORMAL;
    vif.awqos    = 4'h0;
    vif.awregion = 4'h0;
    vif.awvalid  = 1'b0;
    vif.wdata    = 32'h0;
    vif.wstrb    = 4'h0;
    vif.wlast    = 1'b0;
    vif.wvalid   = 1'b0;
    vif.bready   = 1'b0;
    vif.arid     = '0;
    vif.araddr   = 32'h0;
    vif.arlen    = 8'h0;
    vif.arsize   = AXI_BURST_SIZE_WORD;
    vif.arburst  = AXI_BURST_TYPE_INCR;
    vif.arlock   = 1'b0;
    vif.arcache  = 4'h0;
    vif.arprot   = AXI_PROTECTION_NORMAL;
    vif.arqos    = 4'h0;
    vif.arregion = 4'h0;
    vif.arvalid  = 1'b0;
    vif.rready   = 1'b0;
    repeat (3) @(negedge vif.aclk);
    vif.aresetn  = 1'b1;
    @(negedge vif.aclk);
  endtask

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    apply_reset();
    base_sequence = peripheral_uvm_sequence::type_id::create("base_sequence");
    base_sequence.count = 4;
    environment.scoreboard.expected_cnt = base_sequence.total_transactions();
    base_sequence.start(environment.agent.sequencer);
    repeat (4) @(posedge vif.aclk);
    phase.drop_objection(this);
  endtask
endclass
