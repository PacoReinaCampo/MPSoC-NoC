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

// Share route generation and directed scenarios across the test environment.
package peripheral_noc_generator_pkg;
  import peripheral_noc_transaction_pkg::*;

  // Route coverage and directed packet counts.
  localparam int PACKETS = 9;
  localparam int ROUTES = 704;
  localparam int FIRST_ROUTE_ID = 1000;

  // Decode the route index into a fabric, endpoint pair and virtual channel.
  function automatic peripheral_noc_transaction_t route(input int index  /* Position in the sequence. */);
    // Expected transaction for the current comparison.
    peripheral_noc_transaction_t request;
    int                          offset;
    int                          nodes;
    int                          routes_at_node_count;

    offset = index;
    for (int fabric = 0; fabric < 4; fabric++) begin
      nodes                = fabric == 0 ? 4 : 2 << fabric;
      routes_at_node_count = 2 * nodes * nodes;
      if (offset < routes_at_node_count) begin
        request.network     = fabric;
        request.source      = offset / (2 * nodes);
        request.destination = (offset / 2) % nodes;
        request.channel     = offset % 2;
        request.length      = 1;
        request.stall       = 0;
        request.packet_id   = FIRST_ROUTE_ID + index;
        return request;
      end
      offset -= routes_at_node_count;
    end
    $fatal(1, "Unknown NoC route %0d", index);
    return '0;
  endfunction

  // Select a directed transfer by packet identifier.
  function automatic peripheral_noc_transaction_t packet(input int packet_id);  // Packet identifier.
    case (packet_id)
      1: packet = {32'd0, 32'd0, 32'd3, 32'd0, 32'd8, 32'd24, 32'd1};
      2: packet = {32'd0, 32'd3, 32'd0, 32'd1, 32'd8, 32'd20, 32'd2};
      3: packet = {32'd0, 32'd1, 32'd2, 32'd0, 32'd1, 32'd0, 32'd3};
      4: packet = {32'd1, 32'd0, 32'd3, 32'd0, 32'd8, 32'd24, 32'd4};
      5: packet = {32'd1, 32'd3, 32'd0, 32'd1, 32'd3, 32'd12, 32'd5};
      6: packet = {32'd2, 32'd0, 32'd2, 32'd0, 32'd3, 32'd12, 32'd6};
      7: packet = {32'd2, 32'd3, 32'd2, 32'd1, 32'd3, 32'd0, 32'd7};
      8: packet = {32'd3, 32'd0, 32'd8, 32'd0, 32'd8, 32'd24, 32'd8};
      9: packet = {32'd3, 32'd8, 32'd0, 32'd1, 32'd3, 32'd12, 32'd9};

      default: $fatal(1, "Unknown NoC packet %0d", packet_id);
    endcase
  endfunction
endpackage
