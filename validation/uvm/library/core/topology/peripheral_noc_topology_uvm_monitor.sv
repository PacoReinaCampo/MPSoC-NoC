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

// Capture accepted transfers for checking.
class peripheral_uvm_monitor extends uvm_monitor;
  `uvm_component_utils(peripheral_uvm_monitor)

  // Interface handle for transaction-level access.
  peripheral_uvm_virtual_interface_t vif;
  uvm_analysis_imp #(peripheral_uvm_sequence_item, peripheral_uvm_monitor) expected;
  uvm_analysis_port #(peripheral_uvm_sequence_item) observed;
  peripheral_uvm_sequence_item pending;
  int source_lane;
  int output_lane;
  int sent;
  int received;

  // Register the component with its parent.
  function new(input string name,  // UVM instance name.
               input uvm_component parent);  // Enclosing UVM component.
    super.new(name, parent);
    expected = new("expected", this);
    observed = new("observed", this);
  endfunction

  // Set up component resources before the connection phase.
  function void build_phase(input uvm_phase phase  /* Build phase context. */);
    super.build_phase(phase);
    if (!uvm_config_db#(peripheral_uvm_virtual_interface_t)::get(this, "", "vif", vif))
      `uvm_fatal("NOC", "Monitor interface is missing")
  endfunction

  // Compare an observed transaction with the reference model.
  function void write(input peripheral_uvm_sequence_item item);  // Transaction to check.
    // Expected transaction for the current comparison.
    peripheral_noc_transaction_t request;

    if (pending != null) `uvm_fatal("NOC", "Pending packet was not fully observed")
    pending     = item;
    request     = item.request;
    source_lane = 2 * request.source + request.channel;
    output_lane = 2 * request.destination + request.channel;
    sent        = 0;
    received    = 0;
  endfunction

  // Sample transactions and forward them for comparison.
  task run_phase(input uvm_phase phase  /* Run phase context. */);
    // Sequence item for the current transfer.
    peripheral_uvm_sequence_item item;
    peripheral_noc_sample_t      sample;
    peripheral_noc_transaction_t request;

    forever begin
      @(posedge vif.clk);
      if (pending != null) begin
        sample  = vif.snapshot(source_lane, output_lane);
        request = pending.request;
        if (sample.unexpected_valid)
          `uvm_fatal("NOC", $sformatf("Unexpected destination or virtual channel for packet %0d", request.packet_id))
        if (sample.input_handshake) sent++;
        if (sample.output_handshake) begin
          item         = peripheral_uvm_sequence_item::type_id::create("observed_flit");
          item.request = request;
          item.index   = received;
          item.sent    = sent;
          item.data    = sample.output_data;
          item.last    = sample.output_last;
          observed.write(item);
          received++;
          if (received == request.length) pending = null;
        end
      end
    end
  endtask
endclass
