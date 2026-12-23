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

// Drive one packet and check completion at its destination.
task automatic transfer(input peripheral_noc_transaction_t packet,  // Packet under test.
                        input bit check_payload = 1);  // Enable payload comparison.
  // Lane indices and progress counters for the active transfer.
  int          source_lane;
  int          destination_lane;
  int          length;
  int          sent;
  int          received;
  logic [31:0] mask;
  logic [31:0] held_flit;
  logic        held_last;
  bit          input_pending;
  bit          output_pending;

  source_lane      = 2 * packet.source + packet.channel;
  destination_lane = 2 * packet.destination + packet.channel;
  mask             = 32'b1 << destination_lane;
  length           = packet.length;
  sent             = 0;
  received         = 0;
  input_pending    = 0;
  output_pending   = 0;

  @(negedge clk);
  network = packet.network[1:0];
  rst     = 0;

  for (int cycle = 0; cycle < 160 && received < length; cycle++) begin
    drive(packet, source_lane, mask, sent, cycle, input_pending);
    @(posedge clk);
    if (output_pending && (out_valid[destination_lane] !== 1'b1 || out_flit[32*destination_lane+:32] !== held_flit ||
                           out_last[destination_lane] !== held_last))
      $fatal(1, "Output changed while stalled on lane %0d", destination_lane);
    input_pending  = in_valid[source_lane] && !in_ready[source_lane];
    output_pending = out_valid[destination_lane] && !out_ready[destination_lane];
    held_flit      = out_flit[32*destination_lane+:32];
    held_last      = out_last[destination_lane];
    observe(packet, source_lane, destination_lane, mask, sent, received, check_payload);
    @(negedge clk);
  end

  in_valid  = '0;
  in_last   = '0;
  out_ready = '1;
  if (sent != packet.length || received != packet.length)
    $fatal(
      1, "Network %0d packet %0d: timeout (%0d sent, %0d received)", packet.network, packet.packet_id, sent, received
    );

  repeat (8) begin
    @(posedge clk);
    if (out_valid !== 32'b0) $fatal(1, "Network %0d packet %0d: duplicate flit", packet.network, packet.packet_id);
  end
endtask

// Check arbitration and progress when multiple sources compete.
task automatic exercise_contention();
  // Track arbitration, stalls and progress across competing streams.
  int          sent         [3];
  int          received     [3];
  int          active       [2];
  int          remaining;
  int          lane;
  int          source;
  int          sequence_id;
  int          flit_index;
  int          stall_cycles;
  logic [31:0] data;
  logic [31:0] held_flit;
  logic        held_last;
  bit          stalled;

  remaining    = 18;
  stall_cycles = 0;
  stalled      = 0;
  for (int stream = 0; stream < 3; stream++) begin
    sent[stream]     = 0;
    received[stream] = 0;
  end
  active[0] = -1;
  active[1] = -1;

  @(negedge clk);
  rst     = 0;
  network = 0;
  for (int cycle = 0; cycle < 100 && remaining != 0; cycle++) begin
    out_ready = '1;
    if (cycle < 8) out_ready[6] = 0;
    if (cycle < 4) out_ready[7] = 0;
    for (int stream = 0; stream < 3; stream++) begin
      lane                 = 2 * stream + (stream == 2);
      sequence_id          = 100 + 2 * stream + sent[stream] / 3;
      flit_index           = sent[stream] % 3;
      in_valid[lane]       = sent[stream] < 6;
      in_flit[32*lane+:32] = flit(flit_index, 3, sequence_id);
      in_last[lane]        = flit_index == 2;
    end

    @(posedge clk);
    if (stalled && (out_valid[6] !== 1'b1 || out_flit[32*6+:32] !== held_flit || out_last[6] !== held_last))
      $fatal(1, "Contended output changed while stalled");
    stalled = out_valid[6] && !out_ready[6];
    if (stalled && out_ready[7]) stall_cycles++;
    held_flit = out_flit[32*6+:32];
    held_last = out_last[6];

    for (int stream = 0; stream < 3; stream++) begin
      lane = 2 * stream + (stream == 2);
      if (in_valid[lane] && in_ready[lane]) sent[stream]++;
    end

    if ((out_valid & ~32'hc0) !== 0 || $isunknown(out_valid[7:6]) || out_valid[7:6] == 2'b11)
      $fatal(1, "Invalid output during contention");
    for (int channel = 0; channel < 2; channel++) begin
      lane = 6 + channel;
      if (out_valid[lane] && out_ready[lane]) begin
        data   = out_flit[32*lane+:32];
        source = active[channel];
        if (source < 0) begin
          if ($isunknown(data) || data[26:0] < 100 || data[26:0] > 105)
            $fatal(1, "Unexpected packet header during contention");
          source = (int'(data[26:0]) - 100) / 2;
          if (int'(source == 2) != channel) $fatal(1, "Unexpected virtual channel during contention");
          active[channel] = source;
        end
        flit_index  = received[source] % 3;
        sequence_id = 100 + 2 * source + received[source] / 3;
        if (received[source] >= sent[source] || data !== flit(
            flit_index, 3, sequence_id
          ) || out_last[lane] !== (flit_index == 2))
          $fatal(1, "Incorrect flit during contention, source %0d", source);
        received[source]++;
        remaining--;
        if (flit_index == 2) active[channel] = -1;
        if ((received[2] == 6 && received[0] + received[1] == 0) || (received[0] + received[1] == 12 && received[2] == 0
            ) || (received[0] == 6 && received[1] == 0) || (received[1] == 6 && received[0] == 0))
          $fatal(1, "Unfair service under contention");
      end
    end
    @(negedge clk);
  end
  in_valid = '0;
  in_last  = '0;
  if (remaining != 0 || stall_cycles < 2) $fatal(1, "Incomplete contention or backpressure coverage");
  repeat (8) begin
    @(posedge clk);
    if (out_valid !== 0) $fatal(1, "Duplicate flit after contention");
  end
endtask

// Assert reset during traffic and check for stale flits.
task automatic exercise_reset();
  // Track whether traffic was accepted and buffered before reset.
  bit accepted;
  bit buffered;

  accepted = 0;
  buffered = 0;
  @(negedge clk);
  in_valid[0]   = 1;
  in_flit[31:0] = flit(0, 3, 106);
  out_ready     = '0;
  for (int cycle = 0; cycle < 30 && !buffered; cycle++) begin
    @(posedge clk);
    accepted |= in_valid[0] && in_ready[0];
    buffered = accepted && out_valid[6];
    @(negedge clk);
    if (accepted) in_valid[0] = 0;
  end
  if (!buffered) $fatal(1, "Reset test did not reach a pending output");
  rst = 1;
  repeat (2) @(posedge clk);
  @(negedge clk);
  rst       = 0;
  out_ready = '1;
  repeat (8) begin
    @(posedge clk);
    if (out_valid !== 0) $fatal(1, "Pre-reset flit remained visible after reset");
  end
endtask

// Exercise every source, destination and channel combination.
task automatic exercise_routes();
  for (int index = 0; index < ROUTES; index++) transfer(route(index));
endtask
