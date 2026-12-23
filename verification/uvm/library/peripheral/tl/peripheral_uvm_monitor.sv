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
//              UVM PERIPHERAL Monitor                                        //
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

// Capture accepted transfers for checking.
class peripheral_uvm_monitor extends uvm_monitor;
  `uvm_component_utils(peripheral_uvm_monitor)
  // Interface handle for transaction-level access.
  virtual peripheral_design_if vif;
  uvm_analysis_port #(peripheral_uvm_sequence_item) item_collect_port;

  // Register the component with its parent.
  function new(input string name = "monitor",  // UVM instance name.
               input uvm_component parent = null);  // Enclosing UVM component.
    super.new(name, parent);
    item_collect_port = new("item_collect_port", this);
  endfunction

  // Set up component resources before the connection phase.
  function void build_phase(input uvm_phase phase  /* Build phase context. */);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual peripheral_design_if)::get(this, "", "vif", vif))
      `uvm_fatal(get_type_name(), "Virtual interface not set")
  endfunction

  // Sample transactions and forward them for comparison.
  task run_phase(input uvm_phase phase);  // Run phase context.
    // Retain request fields until the response is sampled.
    logic                        [31:0] cap_addr;
    logic                        [31:0] cap_data;
    logic                        [ 3:0] cap_mask;
    logic                               cap_write;
    peripheral_uvm_sequence_item        obs;
    forever begin
      @(posedge vif.clk);
      if (!vif.rst) begin
        if (vif.a_valid && vif.a_ready) begin
          cap_addr  = vif.a_address;
          cap_data  = vif.a_data;
          cap_mask  = vif.a_mask;
          cap_write = (vif.a_opcode == OPCODE_TL_A_PUT_FULL_DATA || vif.a_opcode == OPCODE_TL_A_PUT_PARTIAL_DATA);
        end
        if (vif.d_valid && vif.d_ready) begin
          obs          = peripheral_uvm_sequence_item::type_id::create("obs");
          obs.addr     = cap_addr;
          obs.is_write = cap_write;
          obs.strb     = cap_mask;
          obs.wdata    = cap_data;
          obs.rdata    = vif.d_data;
          obs.err      = vif.d_denied;
          @(negedge vif.clk);
          obs.irq = vif.irq;
          item_collect_port.write(obs);
        end
      end
    end
  endtask
endclass
