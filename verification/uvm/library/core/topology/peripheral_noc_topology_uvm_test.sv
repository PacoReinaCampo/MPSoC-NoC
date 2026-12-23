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

`include "uvm_macros.svh"

// Share topology test components across the test environment.
package peripheral_noc_uvm_pkg;
  import uvm_pkg::*;
  import peripheral_noc_transaction_pkg::*;
  import peripheral_noc_generator_pkg::*;
  import peripheral_noc_uvm_interface_pkg::*;

  `include "peripheral_noc_topology_uvm_sequence_item.sv"
  `include "peripheral_noc_topology_uvm_sequence.sv"
  `include "peripheral_noc_topology_uvm_sequencer.sv"
  `include "peripheral_noc_topology_uvm_driver.sv"
  `include "peripheral_noc_topology_uvm_monitor.sv"
  `include "peripheral_noc_topology_uvm_scoreboard.sv"
  `include "peripheral_noc_topology_uvm_agent.sv"
  `include "peripheral_noc_topology_uvm_environment.sv"

  // Coordinate the stimulus and completion checks.
  class peripheral_uvm_test extends uvm_test;
    `uvm_component_utils(peripheral_uvm_test)

    // Container for stimulus and checking components.
    peripheral_uvm_environment environment;

    // Initialize the UVM object identity.
    function new(input string name,  // UVM instance name.
                 input uvm_component parent);  // Enclosing UVM component.
      super.new(name, parent);
    endfunction

    // Set up component resources before the connection phase.
    function void build_phase(input uvm_phase phase  /* Build phase context. */);
      super.build_phase(phase);
      environment = peripheral_uvm_environment::type_id::create("environment", this);
    endfunction

    // Launch the verification scenario.
    task run_phase(input uvm_phase phase  /* Run phase context. */);
      // Stimulus issued through the active sequencer.
      peripheral_uvm_sequence stimulus;

      phase.raise_objection(this);
      stimulus = peripheral_uvm_sequence::type_id::create("stimulus");
      stimulus.start(environment.agent.sequencer);
      phase.drop_objection(this);
    endtask

    // Report the final verification outcome.
    function void report_phase(input uvm_phase phase  /* Report phase context. */);
      super.report_phase(phase);
      $display("NoC core PASS");
    endfunction
  endclass
endpackage
