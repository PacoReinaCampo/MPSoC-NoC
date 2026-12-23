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
//              UVM BFM Driver Class                                          //
//              AMBA4 AXI4 Bus Interface                                      //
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

// Drive transactions on the test interface.
class peripheral_uvm_driver extends uvm_driver #(peripheral_uvm_sequence_item);
  `uvm_component_utils(peripheral_uvm_driver)
  // Interface handle for transaction-level access.
  virtual peripheral_design_if vif;

  // Register the component with its parent.
  function new(input string name = "peripheral_uvm_driver",  // UVM instance name.
               input uvm_component parent = null);  // Enclosing UVM component.
    super.new(name, parent);
  endfunction

  // Set up component resources before the connection phase.
  function void build_phase(input uvm_phase phase  /* Build phase context. */);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual peripheral_design_if)::get(this, "", "vif", vif))
      `uvm_fatal(get_type_name(), "Virtual interface not set")
  endfunction

  // Consume requests and drive the transfer signals.
  task run_phase(input uvm_phase phase);  // Run phase context.
    // Current transfer and its sampled bus values.
    peripheral_uvm_sequence_item tr;
    forever begin
      seq_item_port.get_next_item(tr);
      if (tr.is_write) begin
        @(negedge vif.aclk);
        vif.awid    = tr.addr[5:2];
        vif.awaddr  = tr.addr;
        vif.awlen   = 8'd0;
        vif.awsize  = AXI_BURST_SIZE_WORD;
        vif.awburst = AXI_BURST_TYPE_INCR;
        vif.awvalid = 1'b1;
        @(posedge vif.aclk);
        while (vif.awready !== 1'b1) @(posedge vif.aclk);

        @(negedge vif.aclk);
        vif.awvalid = 1'b0;
        vif.wdata   = tr.wdata;
        vif.wstrb   = tr.strb;
        vif.wlast   = 1'b1;
        vif.wvalid  = 1'b1;
        @(posedge vif.aclk);
        while (vif.wready !== 1'b1) @(posedge vif.aclk);

        @(negedge vif.aclk);
        vif.wvalid = 1'b0;
        vif.wlast  = 1'b0;
        vif.bready = 1'b1;
        @(posedge vif.aclk);
        while (vif.bvalid !== 1'b1) @(posedge vif.aclk);
        @(negedge vif.aclk);
        vif.bready = 1'b0;
      end else begin
        @(negedge vif.aclk);
        vif.arid    = tr.addr[5:2];
        vif.araddr  = tr.addr;
        vif.arlen   = 8'd0;
        vif.arsize  = AXI_BURST_SIZE_WORD;
        vif.arburst = AXI_BURST_TYPE_INCR;
        vif.arvalid = 1'b1;
        @(posedge vif.aclk);
        while (vif.arready !== 1'b1) @(posedge vif.aclk);

        @(negedge vif.aclk);
        vif.arvalid = 1'b0;
        vif.rready  = 1'b1;
        @(posedge vif.aclk);
        while (vif.rvalid !== 1'b1) @(posedge vif.aclk);
        @(negedge vif.aclk);
        vif.rready = 1'b0;
      end
      seq_item_port.item_done();
    end
  endtask
endclass
