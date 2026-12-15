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
//              UVM PERIPHERAL Driver                                         //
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

class peripheral_uvm_driver extends uvm_driver #(peripheral_uvm_sequence_item);
  `uvm_component_utils(peripheral_uvm_driver)
  virtual peripheral_design_if vif;
  logic [3:0] next_src = 4'h1;

  function new(string name = "peripheral_uvm_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual peripheral_design_if)::get(this, "", "vif", vif))
      `uvm_fatal(get_type_name(), "Virtual interface not set")
  endfunction

  task run_phase(uvm_phase phase);
    peripheral_uvm_sequence_item tr;
    forever begin
      seq_item_port.get_next_item(tr);
      @(negedge vif.clk);
      vif.a_valid   = 1'b1;
      vif.a_opcode  = tr.is_write ? ((tr.strb == 4'hF) ? TL_A_PUT_FULL_DATA : TL_A_PUT_PARTIAL_DATA)
                                  : TL_A_GET;
      vif.a_param   = 3'd0;
      vif.a_size    = 3'd2;
      vif.a_source  = next_src;
      vif.a_address = tr.addr;
      vif.a_mask    = tr.is_write ? tr.strb : 4'hF;
      vif.a_data    = tr.wdata;
      vif.a_corrupt = 1'b0;
      do @(posedge vif.clk); while (!vif.a_ready);
      @(negedge vif.clk);
      vif.a_valid = 1'b0;
      vif.d_ready = 1'b1;
      do @(posedge vif.clk); while (!vif.d_valid);
      @(negedge vif.clk);
      vif.d_ready = 1'b0;
      next_src = next_src + 4'h1;
      repeat (tr.wait_cycles) @(posedge vif.clk);
      seq_item_port.item_done();
    end
  endtask
endclass
