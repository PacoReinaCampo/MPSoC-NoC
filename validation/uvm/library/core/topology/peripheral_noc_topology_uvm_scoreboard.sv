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

// Check completed transactions against expected values.
class peripheral_uvm_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(peripheral_uvm_scoreboard)

  // Observed response for comparison.
  uvm_analysis_imp #(peripheral_uvm_sequence_item, peripheral_uvm_scoreboard) observed;
  int checked;

  // Register the component with its parent.
  function new(input string name,  // UVM instance name.
               input uvm_component parent);  // Enclosing UVM component.
    super.new(name, parent);
    observed = new("observed", this);
  endfunction

  // Compare an observed transaction with the reference model.
  function void write(input peripheral_uvm_sequence_item item  /* Transaction to check. */);
    // Expected transaction for the current comparison.
    peripheral_noc_transaction_t request;
    int                          expected_id;

    request     = item.request;
    expected_id = checked < ROUTES ? FIRST_ROUTE_ID + checked : checked - ROUTES + 1;
    if (request.packet_id != expected_id || item.index >= item.sent || item.data !== flit(
        item.index, request.destination, request.packet_id
      ) || item.last !== (item.index == request.length - 1))
      `uvm_fatal("NOC", $sformatf("Wrong data, order or last for packet %0d flit %0d", request.packet_id, item.index))
    if (item.last) checked++;
  endfunction

  // Check the accumulated results after stimulus completes.
  function void check_phase(input uvm_phase phase  /* Check phase context. */);
    super.check_phase(phase);
    if (checked != ROUTES + PACKETS)
      `uvm_fatal("NOC", $sformatf("Expected %0d completed NoC packets, got %0d", ROUTES + PACKETS, checked))
  endfunction
endclass
