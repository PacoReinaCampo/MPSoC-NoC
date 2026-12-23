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

// Connect routers and terminate boundary ports in a 4D mesh.
module peripheral_noc_mesh4d #(
  // Configure the payload width in bits and the link geometry.
  parameter FLIT_WIDTH = 32,
  parameter CHANNELS   = 1,

  // Choose whether channels share physical flit wires.
  parameter logic ENABLE_VCHANNELS = 1,

  // Number of positions along the fourth axis.
  parameter T = 'x,
  parameter X = 'x,
  parameter Y = 'x,
  parameter Z = 'x,

  // Input and output FIFO capacities are measured in flits.
  parameter BUFFER_SIZE_IN  = 4,
  parameter BUFFER_SIZE_OUT = 4,

  // Flattened router count used for the tile interfaces.
  parameter NODES = X * Y * Z * T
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
  localparam FWARD = 1;
  localparam UP = 2;
  localparam NORTH = 3;
  localparam EAST = 4;
  localparam BWARD = 5;
  localparam DOWN = 6;
  localparam SOUTH = 7;
  localparam WEST = 8;

  // Those are direction codings that match the wiring indices
  // above. The router is configured to use those to select the
  // proper output port.
  localparam DIR_LOCAL = 9'b000000001;
  localparam DIR_FWARD = 9'b000000010;
  localparam DIR_UP = 9'b000000100;
  localparam DIR_NORTH = 9'b000001000;
  localparam DIR_EAST = 9'b000010000;
  localparam DIR_BWARD = 9'b000100000;
  localparam DIR_DOWN = 9'b001000000;
  localparam DIR_SOUTH = 9'b010000000;
  localparam DIR_WEST = 9'b100000000;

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
  genvar z;
  genvar t;

  // Incoming links indexed by tile, port and channel.
  wire [8:0][PCHANNELS-1:0][FLIT_WIDTH-1:0] node_in_flit  [0:NODES-1];
  wire [8:0][PCHANNELS-1:0]                 node_in_last  [0:NODES-1];
  wire [8:0][ CHANNELS-1:0]                 node_in_valid [0:NODES-1];
  wire [8:0][ CHANNELS-1:0]                 node_in_ready [0:NODES-1];
  wire [8:0][PCHANNELS-1:0][FLIT_WIDTH-1:0] node_out_flit [0:NODES-1];
  wire [8:0][PCHANNELS-1:0]                 node_out_last [0:NODES-1];
  wire [8:0][ CHANNELS-1:0]                 node_out_valid[0:NODES-1];
  wire [8:0][ CHANNELS-1:0]                 node_out_ready[0:NODES-1];

  // Channel-local data and handshake connections to the router.
  wire [8:0][FLIT_WIDTH-1:0] phys_in_flit;
  wire [8:0]                 phys_in_last;
  wire [8:0]                 phys_in_valid;
  wire [8:0]                 phys_in_ready;
  wire [8:0][FLIT_WIDTH-1:0] phys_out_flit;
  wire [8:0]                 phys_out_last;
  wire [8:0]                 phys_out_valid;
  wire [8:0]                 phys_out_ready;

  //////////////////////////////////////////////////////////////////////////////
  // Functions
  //////////////////////////////////////////////////////////////////////////////

  // Get the node number
  function integer node_num(input integer x,  // Position on the X axis.
                            input integer y,  // Position on the Y axis.
                            input integer z,  // Position on the Z axis.
                            input integer t);
    node_num = x + y * X + z * X * Y + t * X * Y * Z;
  endfunction

  // Get the node up of position
  function integer fward_of(input integer x,  // Position on the X axis.
                            input integer y,  // Position on the Y axis.
                            input integer z,  // Position on the Z axis.
                            input integer t);
    fward_of = x + y * X + z * X * Y + (t + 1) * X * Y * Z;
  endfunction

  // Get the node up of position
  function integer up_of(input integer x,  // Position on the X axis.
                         input integer y,  // Position on the Y axis.
                         input integer z,  // Position on the Z axis.
                         input integer t);
    up_of = x + y * X + (z + 1) * X * Y + t * X * Y * Z;
  endfunction

  // Get the node north of position
  function integer north_of(input integer x,  // Position on the X axis.
                            input integer y,  // Position on the Y axis.
                            input integer z,  // Position on the Z axis.
                            input integer t);
    north_of = x + (y + 1) * X + z * X * Y + t * X * Y * Z;
  endfunction

  // Get the node east of position
  function integer east_of(input integer x,  // Position on the X axis.
                           input integer y,  // Position on the Y axis.
                           input integer z,  // Position on the Z axis.
                           input integer t);
    east_of = (x + 1) + y * X + z * X * Y + t * X * Y * Z;
  endfunction

  // Get the node down of position
  function integer bward_of(input integer x,  // Position on the X axis.
                            input integer y,  // Position on the Y axis.
                            input integer z,  // Position on the Z axis.
                            input integer t);
    bward_of = x + y * X + z * X * Y + (t - 1) * X * Y * Z;
  endfunction

  // Get the node down of position
  function integer down_of(input integer x,  // Position on the X axis.
                           input integer y,  // Position on the Y axis.
                           input integer z,  // Position on the Z axis.
                           input integer t);
    down_of = x + y * X + (z - 1) * X * Y + t * X * Y * Z;
  endfunction

  // Get the node south of position
  function integer south_of(input integer x,  // Position on the X axis.
                            input integer y,  // Position on the Y axis.
                            input integer z,  // Position on the Z axis.
                            input integer t);
    south_of = x + (y - 1) * X + z * X * Y + t * X * Y * Z;
  endfunction

  // Get the node west of position
  function integer west_of(input integer x,  // Position on the X axis.
                           input integer y,  // Position on the Y axis.
                           input integer z,  // Position on the Z axis.
                           input integer t);
    west_of = (x - 1) + y * X + z * X * Y + t * X * Y * Z;
  endfunction

  // This generates the lookup table for each individual node
  function [NODES-1:0][8:0] gen_routes(input integer x,  // Position on the X axis.
                                       input integer y,  // Position on the Y axis.
                                       input integer z,  // Position on the Z axis.
                                       input integer t);
    // Destination coordinates for constructing the routing table.
    integer       td;
    integer       zd;
    integer       yd;
    integer       xd;
    integer       nd;
    reg     [8:0] d;

    gen_routes = {NODES{9'b000000000}};

    for (td = 0; td < T; td = td + 1) begin : blk_destination_t
      for (zd = 0; zd < Z; zd = zd + 1) begin : blk_destination_z
        for (yd = 0; yd < Y; yd = yd + 1) begin : blk_destination_y
          for (xd = 0; xd < X; xd = xd + 1) begin : blk_destination_x
            nd = node_num(xd, yd, zd, td);
            if (xd != x) d = xd < x ? DIR_WEST : DIR_EAST;
            else if (yd != y) d = yd < y ? DIR_SOUTH : DIR_NORTH;
            else if (zd != z) d = zd < z ? DIR_DOWN : DIR_UP;
            else if (td != t) d = td < t ? DIR_BWARD : DIR_FWARD;
            else d = DIR_LOCAL;
            gen_routes[nd] = d;
          end
        end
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
    for (t = 0; t < T; t = t + 1) begin : gen_t_coordinate
      for (z = 0; z < Z; z = z + 1) begin : gen_z_coordinate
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

                .in_flit (in_flit[node_num(x, y, z, t)]),
                .in_last (in_last[node_num(x, y, z, t)]),
                .in_valid(in_valid[node_num(x, y, z, t)]),
                .in_ready(in_ready[node_num(x, y, z, t)]),

                .out_flit (node_in_flit[node_num(x, y, z, t)][LOCAL][0]),
                .out_last (node_in_last[node_num(x, y, z, t)][LOCAL][0]),
                .out_valid(node_in_valid[node_num(x, y, z, t)][LOCAL]),
                .out_ready(node_in_ready[node_num(x, y, z, t)][LOCAL])
              );

              // Replicate the flit to all output channels and the
              // rest is just wiring
              for (c = 0; c < CHANNELS; c = c + 1) begin : gen_flit_demux
                assign out_flit[node_num(x, y, z, t)][c] = node_out_flit[node_num(x, y, z, t)][LOCAL][0];
                assign out_last[node_num(x, y, z, t)][c] = node_out_last[node_num(x, y, z, t)][LOCAL][0];
              end
              assign out_valid[node_num(x, y, z, t)]             = node_out_valid[node_num(x, y, z, t)][LOCAL];
              assign node_out_ready[node_num(x, y, z, t)][LOCAL] = out_ready[node_num(x, y, z, t)];

              // Instantiate the router. We call a function to
              // generate the routing table
              peripheral_noc_router #(
                .FLIT_WIDTH     (FLIT_WIDTH),
                .VCHANNELS      (CHANNELS),
                .INPUTS         (9),
                .OUTPUTS        (9),
                .BUFFER_SIZE_IN (BUFFER_SIZE_IN),
                .BUFFER_SIZE_OUT(BUFFER_SIZE_OUT),
                .DESTS          (NODES)
              ) u_noc_router (
                .clk(clk),
                .rst(rst),

                .routes(gen_routes(x, y, z, t)),

                .in_flit (node_in_flit[node_num(x, y, z, t)]),
                .in_last (node_in_last[node_num(x, y, z, t)]),
                .in_valid(node_in_valid[node_num(x, y, z, t)]),
                .in_ready(node_in_ready[node_num(x, y, z, t)]),

                .out_flit (node_out_flit[node_num(x, y, z, t)]),
                .out_last (node_out_last[node_num(x, y, z, t)]),
                .out_valid(node_out_valid[node_num(x, y, z, t)]),
                .out_ready(node_out_ready[node_num(x, y, z, t)])
              );
            end else begin : gen_physical_channels
              assign out_flit[node_num(x, y, z, t)]  = node_out_flit[node_num(x, y, z, t)][LOCAL];
              assign out_last[node_num(x, y, z, t)]  = node_out_last[node_num(x, y, z, t)][LOCAL];
              assign out_valid[node_num(x, y, z, t)] = node_out_valid[node_num(x, y, z, t)][LOCAL];

              assign node_out_ready[node_num(x, y, z, t)][LOCAL] = out_ready[node_num(x, y, z, t)];

              assign node_in_flit[node_num(x, y, z, t)][LOCAL]  = in_flit[node_num(x, y, z, t)];
              assign node_in_last[node_num(x, y, z, t)][LOCAL]  = in_last[node_num(x, y, z, t)];
              assign node_in_valid[node_num(x, y, z, t)][LOCAL] = in_valid[node_num(x, y, z, t)];

              assign in_ready[node_num(x, y, z, t)] = node_in_ready[node_num(x, y, z, t)][LOCAL];

              for (c = 0; c < CHANNELS; c = c + 1) begin : gen_physical_channel
                // First we just need to re-arrange the wires a bit
                // because the array structure varies a bit here:
                // The directions and channels and differently
                // multiplexed here. Hence create some helper
                // arrays.

                // Re-wire the ports
                for (p = 0; p < 7; p = p + 1) begin : gen_physical_port
                  assign phys_in_flit[p]  = node_in_flit[node_num(x, y, z, t)][p][c];
                  assign phys_in_last[p]  = node_in_last[node_num(x, y, z, t)][p][c];
                  assign phys_in_valid[p] = node_in_valid[node_num(x, y, z, t)][p][c];

                  assign node_in_ready[node_num(x, y, z, t)][p][c] = phys_in_ready[p];

                  assign node_out_flit[node_num(x, y, z, t)][p][c]  = phys_out_flit[p];
                  assign node_out_last[node_num(x, y, z, t)][p][c]  = phys_out_last[p];
                  assign node_out_valid[node_num(x, y, z, t)][p][c] = phys_out_valid[p];

                  assign phys_out_ready[p] = node_out_ready[node_num(x, y, z, t)][p][c];
                end

                // Instantiate the router. We call a function to
                // generate the routing table
                peripheral_noc_router #(
                  .FLIT_WIDTH(FLIT_WIDTH),
                  .VCHANNELS (1),
                  .INPUTS    (9),
                  .OUTPUTS   (9),
                  .DESTS     (NODES)
                ) u_noc_router (
                  .clk(clk),
                  .rst(rst),

                  .routes(gen_routes(x, y, z, t)),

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
            if (t > 0) begin : gen_backward_link
              assign node_in_flit[node_num(x, y, z, t)][BWARD]   = node_out_flit[bward_of(x, y, z, t)][FWARD];
              assign node_in_last[node_num(x, y, z, t)][BWARD]   = node_out_last[bward_of(x, y, z, t)][FWARD];
              assign node_in_valid[node_num(x, y, z, t)][BWARD]  = node_out_valid[bward_of(x, y, z, t)][FWARD];
              assign node_out_ready[node_num(x, y, z, t)][BWARD] = node_in_ready[bward_of(x, y, z, t)][FWARD];
            end else begin : gen_backward_link_boundary
              assign node_in_flit[node_num(x, y, z, t)][BWARD]   = 'x;
              assign node_in_last[node_num(x, y, z, t)][BWARD]   = 'x;
              assign node_in_valid[node_num(x, y, z, t)][BWARD]  = 0;
              assign node_out_ready[node_num(x, y, z, t)][BWARD] = 0;
            end

            if (t < T - 1) begin : gen_forward_link
              assign node_in_flit[node_num(x, y, z, t)][FWARD]   = node_out_flit[fward_of(x, y, z, t)][BWARD];
              assign node_in_last[node_num(x, y, z, t)][FWARD]   = node_out_last[fward_of(x, y, z, t)][BWARD];
              assign node_in_valid[node_num(x, y, z, t)][FWARD]  = node_out_valid[fward_of(x, y, z, t)][BWARD];
              assign node_out_ready[node_num(x, y, z, t)][FWARD] = node_in_ready[fward_of(x, y, z, t)][BWARD];
            end else begin : gen_forward_link_boundary
              assign node_in_flit[node_num(x, y, z, t)][FWARD]   = 'x;
              assign node_in_last[node_num(x, y, z, t)][FWARD]   = 'x;
              assign node_in_valid[node_num(x, y, z, t)][FWARD]  = 0;
              assign node_out_ready[node_num(x, y, z, t)][FWARD] = 0;
            end

            if (z > 0) begin : gen_down_link
              assign node_in_flit[node_num(x, y, z, t)][DOWN]   = node_out_flit[down_of(x, y, z, t)][UP];
              assign node_in_last[node_num(x, y, z, t)][DOWN]   = node_out_last[down_of(x, y, z, t)][UP];
              assign node_in_valid[node_num(x, y, z, t)][DOWN]  = node_out_valid[down_of(x, y, z, t)][UP];
              assign node_out_ready[node_num(x, y, z, t)][DOWN] = node_in_ready[down_of(x, y, z, t)][UP];
            end else begin : gen_down_link_boundary
              assign node_in_flit[node_num(x, y, z, t)][DOWN]   = 'x;
              assign node_in_last[node_num(x, y, z, t)][DOWN]   = 'x;
              assign node_in_valid[node_num(x, y, z, t)][DOWN]  = 0;
              assign node_out_ready[node_num(x, y, z, t)][DOWN] = 0;
            end

            if (z < Z - 1) begin : gen_up_link
              assign node_in_flit[node_num(x, y, z, t)][UP]   = node_out_flit[up_of(x, y, z, t)][DOWN];
              assign node_in_last[node_num(x, y, z, t)][UP]   = node_out_last[up_of(x, y, z, t)][DOWN];
              assign node_in_valid[node_num(x, y, z, t)][UP]  = node_out_valid[up_of(x, y, z, t)][DOWN];
              assign node_out_ready[node_num(x, y, z, t)][UP] = node_in_ready[up_of(x, y, z, t)][DOWN];
            end else begin : gen_up_link_boundary
              assign node_in_flit[node_num(x, y, z, t)][UP]   = 'x;
              assign node_in_last[node_num(x, y, z, t)][UP]   = 'x;
              assign node_in_valid[node_num(x, y, z, t)][UP]  = 0;
              assign node_out_ready[node_num(x, y, z, t)][UP] = 0;
            end

            if (y > 0) begin : gen_south_link
              assign node_in_flit[node_num(x, y, z, t)][SOUTH]   = node_out_flit[south_of(x, y, z, t)][NORTH];
              assign node_in_last[node_num(x, y, z, t)][SOUTH]   = node_out_last[south_of(x, y, z, t)][NORTH];
              assign node_in_valid[node_num(x, y, z, t)][SOUTH]  = node_out_valid[south_of(x, y, z, t)][NORTH];
              assign node_out_ready[node_num(x, y, z, t)][SOUTH] = node_in_ready[south_of(x, y, z, t)][NORTH];
            end else begin : gen_south_link_boundary
              assign node_in_flit[node_num(x, y, z, t)][SOUTH]   = 'x;
              assign node_in_last[node_num(x, y, z, t)][SOUTH]   = 'x;
              assign node_in_valid[node_num(x, y, z, t)][SOUTH]  = 0;
              assign node_out_ready[node_num(x, y, z, t)][SOUTH] = 0;
            end

            if (y < Y - 1) begin : gen_north_link
              assign node_in_flit[node_num(x, y, z, t)][NORTH]   = node_out_flit[north_of(x, y, z, t)][SOUTH];
              assign node_in_last[node_num(x, y, z, t)][NORTH]   = node_out_last[north_of(x, y, z, t)][SOUTH];
              assign node_in_valid[node_num(x, y, z, t)][NORTH]  = node_out_valid[north_of(x, y, z, t)][SOUTH];
              assign node_out_ready[node_num(x, y, z, t)][NORTH] = node_in_ready[north_of(x, y, z, t)][SOUTH];
            end else begin : gen_north_link_boundary
              assign node_in_flit[node_num(x, y, z, t)][NORTH]   = 'x;
              assign node_in_last[node_num(x, y, z, t)][NORTH]   = 'x;
              assign node_in_valid[node_num(x, y, z, t)][NORTH]  = 0;
              assign node_out_ready[node_num(x, y, z, t)][NORTH] = 0;
            end

            if (x > 0) begin : gen_west_link
              assign node_in_flit[node_num(x, y, z, t)][WEST]   = node_out_flit[west_of(x, y, z, t)][EAST];
              assign node_in_last[node_num(x, y, z, t)][WEST]   = node_out_last[west_of(x, y, z, t)][EAST];
              assign node_in_valid[node_num(x, y, z, t)][WEST]  = node_out_valid[west_of(x, y, z, t)][EAST];
              assign node_out_ready[node_num(x, y, z, t)][WEST] = node_in_ready[west_of(x, y, z, t)][EAST];
            end else begin : gen_west_link_boundary
              assign node_in_flit[node_num(x, y, z, t)][WEST]   = 'x;
              assign node_in_last[node_num(x, y, z, t)][WEST]   = 'x;
              assign node_in_valid[node_num(x, y, z, t)][WEST]  = 0;
              assign node_out_ready[node_num(x, y, z, t)][WEST] = 0;
            end

            if (x < X - 1) begin : gen_east_link
              assign node_in_flit[node_num(x, y, z, t)][EAST]   = node_out_flit[east_of(x, y, z, t)][WEST];
              assign node_in_last[node_num(x, y, z, t)][EAST]   = node_out_last[east_of(x, y, z, t)][WEST];
              assign node_in_valid[node_num(x, y, z, t)][EAST]  = node_out_valid[east_of(x, y, z, t)][WEST];
              assign node_out_ready[node_num(x, y, z, t)][EAST] = node_in_ready[east_of(x, y, z, t)][WEST];
            end else begin : gen_east_link_boundary
              assign node_in_flit[node_num(x, y, z, t)][EAST]   = 'x;
              assign node_in_last[node_num(x, y, z, t)][EAST]   = 'x;
              assign node_in_valid[node_num(x, y, z, t)][EAST]  = 0;
              assign node_out_ready[node_num(x, y, z, t)][EAST] = 0;
            end
          end
        end
      end
    end
  endgenerate
endmodule
