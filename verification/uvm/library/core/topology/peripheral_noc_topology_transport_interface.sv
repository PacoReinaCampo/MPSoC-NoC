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

`timescale 1ns / 1ps

// Provide clocks and transport tasks for the topology tests.
interface peripheral_noc_interface;
  import peripheral_noc_transaction_pkg::*;
  import peripheral_noc_generator_pkg::*;

  // Simulation clock for the transfer interface.
  bit            clk;
  bit            rst = 1;
  logic [   1:0] network = 0;
  logic [1023:0] in_flit = '0;
  logic [  31:0] in_last = '0;
  logic [  31:0] in_valid = '0;
  // Signals returned by the design under test.
  wire  [  31:0] in_ready;
  wire  [1023:0] out_flit;
  wire  [  31:0] out_last;
  wire  [  31:0] out_valid;
  // Independent output backpressure controls.
  logic [  31:0] out_ready = '0;

  // Toggle the test clock every five simulation time units.
  always #5 begin : p_clock
    clk = ~clk;
  end

  // Capture the current interface values for the monitor.
  function automatic peripheral_noc_sample_t snapshot(input int source_lane,  // Selected input lane.
                                                      input int output_lane);  // Lane to observe.
    // Flag valid outputs outside the selected lane.
    logic unexpected;
    unexpected = (out_valid & ~(32'b1 << output_lane)) !== 32'b0;
    return {
      in_valid[source_lane] & in_ready[source_lane],
      unexpected,
      out_valid[output_lane] & out_ready[output_lane],
      out_last[output_lane],
      out_flit[32*output_lane+:32]
    };
  endfunction

  `include "peripheral_noc_topology_transport_driver.sv"
  `include "peripheral_noc_topology_transport_scoreboard.sv"
  `include "peripheral_noc_topology_transport_monitor.sv"
  `include "peripheral_noc_topology_transport_agent.sv"
endinterface
