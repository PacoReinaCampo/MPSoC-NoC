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
class peripheral_monitor;
  // Interface handle for transaction-level access.
  peripheral_virtual_interface_t vif;
  peripheral_scoreboard scoreboard;
  peripheral_noc_transaction_t request;
  int source_lane;
  int output_lane;
  int sent;
  int received;
  bit active;

  // Initialize the monitor with its test resources.
  function new(input peripheral_virtual_interface_t vif,  // Shared test interface.
               input peripheral_scoreboard scoreboard);  // Checker for observed transfers.
    this.vif        = vif;
    this.scoreboard = scoreboard;
  endfunction

  // Initialize the expected destination and transfer counters.
  function void expect_packet(input peripheral_noc_transaction_t packet  /* Packet under test. */);
    request     = packet;
    source_lane = 2 * request.source + request.channel;
    output_lane = 2 * request.destination + request.channel;
    sent        = 0;
    received    = 0;
    active      = 1;
  endfunction

  // Track handshakes and compare accepted output flits.
  function void observe_cycle();
    // Sampled handshake and response information.
    peripheral_noc_sample_t sample;

    if (active) begin
      sample = vif.snapshot(source_lane, output_lane);
      if (sample.unexpected_valid)
        $fatal(1, "Unexpected destination or virtual channel for packet %0d", request.packet_id);
      if (sample.input_handshake) sent++;
      if (sample.output_handshake) begin
        scoreboard.compare(request, received, sent, sample.output_data, sample.output_last);
        received++;
        if (received == request.length) active = 0;
      end
    end
  endfunction
endclass
