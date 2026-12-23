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
//              TileLink TL-UL Bus Interface                                  //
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
      @(negedge vif.clk);
      vif.a_valid = 1'b1;
      vif.a_opcode = tr.is_write ? ((tr.strb == 4'b1111) ? OPCODE_TL_A_PUT_FULL_DATA : OPCODE_TL_A_PUT_PARTIAL_DATA) :
        OPCODE_TL_A_GET;
      vif.a_param = 3'd0;
      vif.a_size = 2'd2;
      vif.a_source = tr.addr[5:2];
      vif.a_address = tr.addr;
      vif.a_mask = tr.is_write ? tr.strb : 4'b1111;
      vif.a_data = tr.wdata;
      vif.a_corrupt = 1'b0;
      vif.d_ready = 1'b1;
      @(posedge vif.clk);
      while (vif.a_ready !== 1'b1) @(posedge vif.clk);

      @(negedge vif.clk);
      vif.a_valid = 1'b0;
      @(posedge vif.clk);
      while (vif.d_valid !== 1'b1) @(posedge vif.clk);
      @(negedge vif.clk);
      vif.d_ready = 1'b0;
      seq_item_port.item_done();
    end
  endtask
endclass
