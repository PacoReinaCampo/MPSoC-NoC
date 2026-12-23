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
//              Peripheral-NoC for MPSoC                                      //
//              Network on Chip for MPSoC                                     //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2018-2019 by the author(s)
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
//   Stefan Wallentowitz <stefan@wallentowitz.de>
//   Andreas Lankes <andreas.lankes@tum.de>
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>

// Arbitrate input channels and retain the selected channel until the last flit of each packet.
module peripheral_noc_mux #(
  // Configure the payload width in bits and the link geometry.
  parameter FLIT_WIDTH = 32,
  parameter CHANNELS   = 2
) (
  // Clock and reset for this interface.
  input clk,
  input rst,

  // Incoming flits and packet boundaries use the valid and ready handshake.
  input      [CHANNELS-1:0][FLIT_WIDTH-1:0] in_flit,
  input      [CHANNELS-1:0]                 in_last,
  input      [CHANNELS-1:0]                 in_valid,
  output reg [CHANNELS-1:0]                 in_ready,

  // Outgoing payload and packet boundaries follow the selected route.
  output reg [FLIT_WIDTH-1:0] out_flit,
  output reg                  out_last,
  output reg                  out_valid,
  input                       out_ready
);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  // Channel selection for the current flit.
  wire [CHANNELS-1:0] select;
  // Current packet ownership and next route selection.
  reg  [CHANNELS-1:0] active;

  // Track whether a packet owns the current route.
  reg active_route;
  reg nxt_active_route;

  // Only idle, ready routes may request a new grant.
  wire [CHANNELS-1:0] req_masked;

  // Channel index for selecting the output payload.
  integer c;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  assign req_masked = {CHANNELS{~active_route & out_ready}} & in_valid;

  // Drive the output payload and last flag from the granted channel.
  always @(*) begin : p_select_flit
    out_flit = {FLIT_WIDTH{1'b0}};
    out_last = 1'b0;
    for (c = 0; c < CHANNELS; c = c + 1) begin
      if (select[c]) begin
        out_flit = in_flit[c];
        out_last = in_last[c];
      end
    end
  end

  // Choose when the current packet may release its input grant.
  always @(*) begin : p_next_route
    nxt_active_route = active_route;
    in_ready         = {CHANNELS{1'b0}};

    if (active_route) begin
      if (|(in_valid & active) && out_ready) begin
        in_ready  = active;
        out_valid = 1;
        if (out_last) begin
          nxt_active_route = 0;
        end
      end else begin
        out_valid = 1'b0;
        in_ready  = 0;
      end
    end else begin
      out_valid = 0;
      if (|in_valid && out_ready) begin
        out_valid        = 1'b1;
        nxt_active_route = ~out_last;
        in_ready         = select;
      end
    end
  end

  // Register the route selection and clear it on reset.
  always @(posedge clk) begin : p_hold_route
    if (rst) begin
      active_route <= 0;
      active       <= {{CHANNELS - 1{1'b0}}, 1'b1};
    end else begin
      active_route <= nxt_active_route;
      active       <= select;
    end
  end

  // Compute a one-hot round-robin grant, retaining the current grant when disabled.
  peripheral_arbiter_rr #(
    .N(CHANNELS)
  ) u_arbiter_rr (
    .nxt_gnt(select),
    .req    (req_masked),
    .gnt    (active),
    .en     (1'b1)
  );
endmodule
