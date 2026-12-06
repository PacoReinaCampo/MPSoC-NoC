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

task automatic transfer(peripheral_noc_transaction packet);
  int source_lane, destination_lane, length, sent, received;
  logic [31:0] mask;

  source_lane = 2*packet.source+packet.channel;
  destination_lane = 2*packet.destination+packet.channel;
  mask = 32'b1 << destination_lane;
  length = packet.length;
  sent = 0;
  received = 0;

  @(negedge clk);
  network = packet.network[1:0];
  rst = 0;

  for (int cycle = 0; cycle < 160 && received < length; cycle++) begin
    drive(packet, source_lane, mask, sent, cycle);
    @(posedge clk);
    observe(packet, source_lane, destination_lane, mask, sent, received);
    @(negedge clk);
  end

  in_valid = '0;
  in_last = '0;
  out_ready = '1;
  if (sent != packet.length || received != packet.length)
    $fatal(1, "Network %0d packet %0d: timeout (%0d sent, %0d received)",
           packet.network, packet.packet_id, sent, received);

  repeat (8) begin
    @(posedge clk);
    if (out_valid !== 32'b0)
      $fatal(1, "Network %0d packet %0d: duplicate flit", packet.network, packet.packet_id);
  end
endtask
