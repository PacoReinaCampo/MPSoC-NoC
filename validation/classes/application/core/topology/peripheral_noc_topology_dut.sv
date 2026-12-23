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
//              MPSoC-RISCV CPU                                               //
//              Network on Chip                                               //
//              AMBA4 AHB-Lite Bus Interface                                  //
//              Wishbone Bus Interface                                        //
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
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>

// Select a router or mesh fabric for each traffic scenario.
module peripheral_noc_design (
  // Fabric selection and per-lane flit handshake signals.
  input  wire          clk,
  input  wire          rst,
  input  wire [   1:0] network,
  input  wire [1023:0] in_flit,
  input  wire [  31:0] in_last,
  input  wire [  31:0] in_valid,
  output wire [  31:0] in_ready,
  output wire [1023:0] out_flit,
  output wire [  31:0] out_last,
  output wire [  31:0] out_valid,
  input  wire [  31:0] out_ready
);
  // Collect returns from each fabric before selecting the active one.
  wire [  31:0] in_ready_network [0:3];
  wire [1023:0] out_flit_network [0:3];
  wire [  31:0] out_last_network [0:3];
  wire [  31:0] out_valid_network[0:3];

  assign in_ready  = in_ready_network[network];
  assign out_flit  = out_flit_network[network];
  assign out_last  = out_last_network[network];
  assign out_valid = out_valid_network[network];

  // Map two stimulus lanes to each physical router port.
  wire [7:0]       router_valid = network == 2'd0 ? in_valid[7:0] : '0;
  wire [3:0][31:0] router_in_flit;
  wire [3:0][31:0] router_out_flit;
  wire [3:0]       router_in_last;
  wire [3:0]       router_out_last;

  // Map a pair of virtual channels onto each router port.
  for (genvar node = 0; node < 4; node++) begin : gen_router_ports
    assign router_in_flit[node]             = router_valid[2*node+1] ? in_flit[64*node+32+:32] : in_flit[64*node+:32];
    assign router_in_last[node]             = router_valid[2*node+1] ? in_last[2*node+1] : in_last[2*node];
    assign out_flit_network[0][64*node+:64] = {2{router_out_flit[node]}};
    assign out_last_network[0][2*node+:2]   = {2{router_out_last[node]}};
  end
  assign in_ready_network[0][31:8]     = '0;
  assign out_flit_network[0][1023:256] = '0;
  assign out_last_network[0][31:8]     = '0;
  assign out_valid_network[0][31:8]    = '0;

  // Pass both virtual channels for each active node.
  peripheral_noc_router #(
    .FLIT_WIDTH(32),
    .VCHANNELS (2),
    .INPUTS    (4),
    .OUTPUTS   (4),
    .DESTS     (4)
  ) u_router_dut (
    .clk      (clk),
    .rst      (rst),
    .routes   (16'h8421),
    .in_flit  (router_in_flit),
    .in_last  (router_in_last),
    .in_valid (router_valid),
    .in_ready (in_ready_network[0][7:0]),
    .out_flit (router_out_flit),
    .out_last (router_out_last),
    .out_valid(out_valid_network[0][7:0]),
    .out_ready(out_ready[7:0])
  );

  // Gate requests to the 2D mesh.
  wire [7:0] mesh2d_valid = network == 2'd1 ? in_valid[7:0] : '0;
  assign in_ready_network[1][31:8]     = '0;
  assign out_flit_network[1][1023:256] = '0;
  assign out_last_network[1][31:8]     = '0;
  assign out_valid_network[1][31:8]    = '0;

  // Pass both virtual channels for each active node.
  peripheral_noc_mesh2d #(
    .FLIT_WIDTH      (32),
    .CHANNELS        (2),
    .ENABLE_VCHANNELS(1),
    .X               (2),
    .Y               (2),
    .NODES           (4)
  ) u_mesh2d_dut (
    .clk      (clk),
    .rst      (rst),
    .in_flit  (in_flit[255:0]),
    .in_last  (in_last[7:0]),
    .in_valid (mesh2d_valid),
    .in_ready (in_ready_network[1][7:0]),
    .out_flit (out_flit_network[1][255:0]),
    .out_last (out_last_network[1][7:0]),
    .out_valid(out_valid_network[1][7:0]),
    .out_ready(out_ready[7:0])
  );

  // Gate requests to the 3D mesh.
  wire [15:0] mesh3d_valid = network == 2'd2 ? in_valid[15:0] : '0;
  assign in_ready_network[2][31:16]    = '0;
  assign out_flit_network[2][1023:512] = '0;
  assign out_last_network[2][31:16]    = '0;
  assign out_valid_network[2][31:16]   = '0;

  // Pass both virtual channels for each active node.
  peripheral_noc_mesh3d #(
    .FLIT_WIDTH      (32),
    .CHANNELS        (2),
    .ENABLE_VCHANNELS(1),
    .X               (2),
    .Y               (2),
    .Z               (2),
    .NODES           (8)
  ) u_mesh3d_dut (
    .clk      (clk),
    .rst      (rst),
    .in_flit  (in_flit[511:0]),
    .in_last  (in_last[15:0]),
    .in_valid (mesh3d_valid),
    .in_ready (in_ready_network[2][15:0]),
    .out_flit (out_flit_network[2][511:0]),
    .out_last (out_last_network[2][15:0]),
    .out_valid(out_valid_network[2][15:0]),
    .out_ready(out_ready[15:0])
  );

  // Gate requests to the 4D mesh.
  wire [31:0] mesh4d_valid = network == 2'd3 ? in_valid[31:0] : '0;

  // Pass both virtual channels for each active node.
  peripheral_noc_mesh4d #(
    .FLIT_WIDTH      (32),
    .CHANNELS        (2),
    .ENABLE_VCHANNELS(1),
    .X               (2),
    .Y               (2),
    .Z               (2),
    .T               (2),
    .NODES           (16)
  ) u_mesh4d_dut (
    .clk      (clk),
    .rst      (rst),
    .in_flit  (in_flit[1023:0]),
    .in_last  (in_last[31:0]),
    .in_valid (mesh4d_valid),
    .in_ready (in_ready_network[3][31:0]),
    .out_flit (out_flit_network[3][1023:0]),
    .out_last (out_last_network[3][31:0]),
    .out_valid(out_valid_network[3][31:0]),
    .out_ready(out_ready[31:0])
  );
endmodule
