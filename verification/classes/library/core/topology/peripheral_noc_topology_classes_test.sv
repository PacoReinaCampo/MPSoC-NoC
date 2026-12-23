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

// Share topology test components across the test environment.
package peripheral_noc_classes_pkg;
  import peripheral_noc_transaction_pkg::*;
  import peripheral_noc_generator_pkg::*;
  import peripheral_noc_classes_interface_pkg::*;

  `include "peripheral_noc_topology_classes_transaction.sv"
  `include "peripheral_noc_topology_classes_generator.sv"
  `include "peripheral_noc_topology_classes_driver.sv"
  `include "peripheral_noc_topology_classes_scoreboard.sv"
  `include "peripheral_noc_topology_classes_monitor.sv"
  `include "peripheral_noc_topology_classes_agent.sv"
  `include "peripheral_noc_topology_classes_environment.sv"

  // Coordinate the stimulus and completion checks.
  class peripheral_test;
    // Container for stimulus and checking components.
    peripheral_environment environment;

    // Initialize the test with its test resources.
    function new(input peripheral_virtual_interface_t vif  /* Shared test interface. */);
      environment = new(vif);
    endfunction

    // Launch the verification scenario.
    task run();
      environment.run();
    endtask
  endclass
endpackage
