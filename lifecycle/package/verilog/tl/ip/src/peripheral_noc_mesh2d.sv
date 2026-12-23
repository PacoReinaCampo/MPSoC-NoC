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
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>

// Connect routers and terminate boundary ports in a 2D mesh.
module peripheral_noc_mesh2d #(
  // Configure the payload width in bits and the link geometry.
  parameter FLIT_WIDTH = 32,
  parameter CHANNELS   = 1,

  // Choose whether channels share physical flit wires.
  parameter logic ENABLE_VCHANNELS = 1,

  // Number of router positions along each active axis.
  parameter X = 'x,
  parameter Y = 'x,

  // Input and output FIFO capacities are measured in flits.
  parameter BUFFER_SIZE_IN  = 4,
  parameter BUFFER_SIZE_OUT = 4,

  // Flattened router count used for the tile interfaces.
  parameter NODES = X * Y
) (
  // Clock and reset for this interface.
  input clk,
  input rst,

  // Incoming flits and packet boundaries use the valid and ready handshake.
  input  [NODES-1:0][CHANNELS-1:0][FLIT_WIDTH-1:0] in_flit,
  input  [NODES-1:0][CHANNELS-1:0]                 in_last,
  input  [NODES-1:0][CHANNELS-1:0]                 in_valid,
  output [NODES-1:0][CHANNELS-1:0]                 in_ready,

  // Outgoing payload and packet boundaries follow the selected route.
  output [NODES-1:0][CHANNELS-1:0][FLIT_WIDTH-1:0] out_flit,
  output [NODES-1:0][CHANNELS-1:0]                 out_last,
  output [NODES-1:0][CHANNELS-1:0]                 out_valid,
  input  [NODES-1:0][CHANNELS-1:0]                 out_ready
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  // Those are indexes into the wiring arrays
  localparam LOCAL = 0;
  localparam NORTH = 1;
  localparam EAST = 2;
  localparam SOUTH = 3;
  localparam WEST = 4;

  // Those are direction codings that match the wiring indices
  // above. The router is configured to use those to select the
  // proper output port.
  localparam DIR_LOCAL = 5'b00001;
  localparam DIR_NORTH = 5'b00010;
  localparam DIR_EAST = 5'b00100;
  localparam DIR_SOUTH = 5'b01000;
  localparam DIR_WEST = 5'b10000;

  // Number of physical channels between routers. This is essentially
  // the number of flits (and last) between the routers.
  localparam PCHANNELS = ENABLE_VCHANNELS ? 1 : CHANNELS;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  // Channel index for selecting the output payload.
  genvar c;
  genvar p;
  genvar x;
  genvar y;

  // Incoming links indexed by tile, port and channel.
  wire [4:0][PCHANNELS-1:0][FLIT_WIDTH-1:0] node_in_flit  [0:NODES-1];
  wire [4:0][PCHANNELS-1:0]                 node_in_last  [0:NODES-1];
  wire [4:0][ CHANNELS-1:0]                 node_in_valid [0:NODES-1];
  wire [4:0][ CHANNELS-1:0]                 node_in_ready [0:NODES-1];
  wire [4:0][PCHANNELS-1:0][FLIT_WIDTH-1:0] node_out_flit [0:NODES-1];
  wire [4:0][PCHANNELS-1:0]                 node_out_last [0:NODES-1];
  wire [4:0][ CHANNELS-1:0]                 node_out_valid[0:NODES-1];
  wire [4:0][ CHANNELS-1:0]                 node_out_ready[0:NODES-1];

  // Channel-local data and handshake connections to the router.
  wire [4:0][FLIT_WIDTH-1:0] phys_in_flit;
  wire [4:0]                 phys_in_last;
  wire [4:0]                 phys_in_valid;
  wire [4:0]                 phys_in_ready;
  wire [4:0][FLIT_WIDTH-1:0] phys_out_flit;
  wire [4:0]                 phys_out_last;
  wire [4:0]                 phys_out_valid;
  wire [4:0]                 phys_out_ready;

  //////////////////////////////////////////////////////////////////////////////
  // Functions
  //////////////////////////////////////////////////////////////////////////////

  // Get the node number
  function integer node_num(input integer x,  // Position on the X axis.
                            input integer y);
    node_num = x + y * X;
  endfunction

  // Get the node north of position
  function integer north_of(input integer x,  // Position on the X axis.
                            input integer y);
    north_of = x + (y + 1) * X;
  endfunction

  // Get the node east of position
  function integer east_of(input integer x,  // Position on the X axis.
                           input integer y);
    east_of = (x + 1) + y * X;
  endfunction

  // Get the node south of position
  function integer south_of(input integer x,  // Position on the X axis.
                            input integer y);
    south_of = x + (y - 1) * X;
  endfunction

  // Get the node west of position
  function integer west_of(input integer x,  // Position on the X axis.
                           input integer y);
    west_of = (x - 1) + y * X;
  endfunction

  // This generates the lookup table for each individual node
  function [NODES-1:0][4:0] gen_routes(input integer x,  // Position on the X axis.
                                       input integer y);
    // Destination coordinates for constructing the routing table.
    integer       yd;
    integer       xd;
    integer       nd;
    reg     [4:0] d;

    gen_routes = {NODES{5'b00000}};

    for (yd = 0; yd < Y; yd++) begin
      for (xd = 0; xd < X; xd++) begin : blk_destination_x
        nd = node_num(xd, yd);
        d  = 5'b00000;
        if ((xd == x) && (yd == y)) begin
          d = DIR_LOCAL;
        end else if (xd == x) begin
          if (yd < y) begin
            d = DIR_SOUTH;
          end else begin
            d = DIR_NORTH;
          end
        end else begin
          if (xd < x) begin
            d = DIR_WEST;
          end else begin
            d = DIR_EAST;
          end
        end  // else: !if(xd==x)
        gen_routes[nd] = d;
      end
    end
  endfunction

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  generate
    // With virtual channels, we generate one router per node and
    // then add a virtual channel muxer between the tiles and the
    // local router input. On the output the "demux" is plain
    // wiring.

    // Arrays of wires between the routers. Each router has a
    // pair of NoC wires per direction and below those are hooked
    // up.
    for (y = 0; y < Y; y = y + 1) begin : gen_y_coordinate
      for (x = 0; x < X; x = x + 1) begin : gen_x_coordinate
        if (ENABLE_VCHANNELS) begin : gen_virtual_channels
          peripheral_noc_vchannel_mux #(
            .FLIT_WIDTH(FLIT_WIDTH),
            .CHANNELS  (CHANNELS)
          )  // Arbitrate local injection into one physical link.
            u_noc_vchannel_mux (
            .clk(clk),
            .rst(rst),

            .in_flit (in_flit[node_num(x, y)]),
            .in_last (in_last[node_num(x, y)]),
            .in_valid(in_valid[node_num(x, y)]),
            .in_ready(in_ready[node_num(x, y)]),

            .out_flit (node_in_flit[node_num(x, y)][LOCAL][0]),
            .out_last (node_in_last[node_num(x, y)][LOCAL][0]),
            .out_valid(node_in_valid[node_num(x, y)][LOCAL]),
            .out_ready(node_in_ready[node_num(x, y)][LOCAL])
          );

          // Replicate the flit to all output channels and the
          // rest is just wiring
          for (c = 0; c < CHANNELS; c = c + 1) begin : gen_flit_demux
            assign out_flit[node_num(x, y)][c] = node_out_flit[node_num(x, y)][LOCAL][0];
            assign out_last[node_num(x, y)][c] = node_out_last[node_num(x, y)][LOCAL][0];
          end
          assign out_valid[node_num(x, y)]             = node_out_valid[node_num(x, y)][LOCAL];
          assign node_out_ready[node_num(x, y)][LOCAL] = out_ready[node_num(x, y)];

          // Instantiate the router. We call a function to
          // generate the routing table
          peripheral_noc_router #(
            .FLIT_WIDTH     (FLIT_WIDTH),
            .VCHANNELS      (CHANNELS),
            .INPUTS         (5),
            .OUTPUTS        (5),
            .BUFFER_SIZE_IN (BUFFER_SIZE_IN),
            .BUFFER_SIZE_OUT(BUFFER_SIZE_OUT),
            .DESTS          (NODES)
          ) u_noc_router (
            .clk(clk),
            .rst(rst),

            .routes(gen_routes(x, y)),

            .in_flit (node_in_flit[node_num(x, y)]),
            .in_last (node_in_last[node_num(x, y)]),
            .in_valid(node_in_valid[node_num(x, y)]),
            .in_ready(node_in_ready[node_num(x, y)]),

            .out_flit (node_out_flit[node_num(x, y)]),
            .out_last (node_out_last[node_num(x, y)]),
            .out_valid(node_out_valid[node_num(x, y)]),
            .out_ready(node_out_ready[node_num(x, y)])
          );
        end else begin : gen_physical_channels
          assign out_flit[node_num(x, y)]  = node_out_flit[node_num(x, y)][LOCAL];
          assign out_last[node_num(x, y)]  = node_out_last[node_num(x, y)][LOCAL];
          assign out_valid[node_num(x, y)] = node_out_valid[node_num(x, y)][LOCAL];

          assign node_out_ready[node_num(x, y)][LOCAL] = out_ready[node_num(x, y)];

          assign node_in_flit[node_num(x, y)][LOCAL]  = in_flit[node_num(x, y)];
          assign node_in_last[node_num(x, y)][LOCAL]  = in_last[node_num(x, y)];
          assign node_in_valid[node_num(x, y)][LOCAL] = in_valid[node_num(x, y)];

          assign in_ready[node_num(x, y)] = node_in_ready[node_num(x, y)][LOCAL];

          for (c = 0; c < CHANNELS; c = c + 1) begin : gen_physical_channel
            // First we just need to re-arrange the wires a bit
            // because the array structure varies a bit here:
            // The directions and channels and differently
            // multiplexed here. Hence create some helper
            // arrays.

            // Re-wire the ports
            for (p = 0; p < 5; p = p + 1) begin : gen_physical_port
              assign phys_in_flit[p]  = node_in_flit[node_num(x, y)][p][c];
              assign phys_in_last[p]  = node_in_last[node_num(x, y)][p][c];
              assign phys_in_valid[p] = node_in_valid[node_num(x, y)][p][c];

              assign node_in_ready[node_num(x, y)][p][c] = phys_in_ready[p];

              assign node_out_flit[node_num(x, y)][p][c]  = phys_out_flit[p];
              assign node_out_last[node_num(x, y)][p][c]  = phys_out_last[p];
              assign node_out_valid[node_num(x, y)][p][c] = phys_out_valid[p];

              assign phys_out_ready[p] = node_out_ready[node_num(x, y)][p][c];
            end

            // Instantiate the router. We call a function to
            // generate the routing table
            peripheral_noc_router #(
              .FLIT_WIDTH(FLIT_WIDTH),
              .VCHANNELS (1),
              .INPUTS    (5),
              .OUTPUTS   (5),
              .DESTS     (NODES)
            ) u_noc_router (
              .clk(clk),
              .rst(rst),

              .routes(gen_routes(x, y)),

              .in_flit (phys_in_flit),
              .in_last (phys_in_last),
              .in_valid(phys_in_valid),
              .in_ready(phys_in_ready),

              .out_flit (phys_out_flit),
              .out_last (phys_out_last),
              .out_valid(phys_out_valid),
              .out_ready(phys_out_ready)
            );
          end
        end

        // The following are all the connections of the routers
        // in the four directions. If the router is on an outer
        // border, tie off.
        if (y > 0) begin : gen_south_link
          assign node_in_flit[node_num(x, y)][SOUTH]   = node_out_flit[south_of(x, y)][NORTH];
          assign node_in_last[node_num(x, y)][SOUTH]   = node_out_last[south_of(x, y)][NORTH];
          assign node_in_valid[node_num(x, y)][SOUTH]  = node_out_valid[south_of(x, y)][NORTH];
          assign node_out_ready[node_num(x, y)][SOUTH] = node_in_ready[south_of(x, y)][NORTH];
        end else begin : gen_south_link_boundary
          assign node_in_flit[node_num(x, y)][SOUTH]   = 'x;
          assign node_in_last[node_num(x, y)][SOUTH]   = 'x;
          assign node_in_valid[node_num(x, y)][SOUTH]  = 0;
          assign node_out_ready[node_num(x, y)][SOUTH] = 0;
        end

        if (y < Y - 1) begin : gen_north_link
          assign node_in_flit[node_num(x, y)][NORTH]   = node_out_flit[north_of(x, y)][SOUTH];
          assign node_in_last[node_num(x, y)][NORTH]   = node_out_last[north_of(x, y)][SOUTH];
          assign node_in_valid[node_num(x, y)][NORTH]  = node_out_valid[north_of(x, y)][SOUTH];
          assign node_out_ready[node_num(x, y)][NORTH] = node_in_ready[north_of(x, y)][SOUTH];
        end else begin : gen_north_link_boundary
          assign node_in_flit[node_num(x, y)][NORTH]   = 'x;
          assign node_in_last[node_num(x, y)][NORTH]   = 'x;
          assign node_in_valid[node_num(x, y)][NORTH]  = 0;
          assign node_out_ready[node_num(x, y)][NORTH] = 0;
        end

        if (x > 0) begin : gen_west_link
          assign node_in_flit[node_num(x, y)][WEST]   = node_out_flit[west_of(x, y)][EAST];
          assign node_in_last[node_num(x, y)][WEST]   = node_out_last[west_of(x, y)][EAST];
          assign node_in_valid[node_num(x, y)][WEST]  = node_out_valid[west_of(x, y)][EAST];
          assign node_out_ready[node_num(x, y)][WEST] = node_in_ready[west_of(x, y)][EAST];
        end else begin : gen_west_link_boundary
          assign node_in_flit[node_num(x, y)][WEST]   = 'x;
          assign node_in_last[node_num(x, y)][WEST]   = 'x;
          assign node_in_valid[node_num(x, y)][WEST]  = 0;
          assign node_out_ready[node_num(x, y)][WEST] = 0;
        end

        if (x < X - 1) begin : gen_east_link
          assign node_in_flit[node_num(x, y)][EAST]   = node_out_flit[east_of(x, y)][WEST];
          assign node_in_last[node_num(x, y)][EAST]   = node_out_last[east_of(x, y)][WEST];
          assign node_in_valid[node_num(x, y)][EAST]  = node_out_valid[east_of(x, y)][WEST];
          assign node_out_ready[node_num(x, y)][EAST] = node_in_ready[east_of(x, y)][WEST];
        end else begin : gen_east_link_boundary
          assign node_in_flit[node_num(x, y)][EAST]   = 'x;
          assign node_in_last[node_num(x, y)][EAST]   = 'x;
          assign node_in_valid[node_num(x, y)][EAST]  = 0;
          assign node_out_ready[node_num(x, y)][EAST] = 0;
        end
      end
    end
  endgenerate
endmodule
