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
//              MPSoC-NoC Verification Template                               //
//              UVM PERIPHERAL Design Wrapper                                 //
//              AMBA4 AXI4 Bus Interface                                      //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2022-2026 by the author(s)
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

import peripheral_axi4_pkg::*;

// Connect the AXI4 test interface to the NoC peripheral.
module peripheral_design #(
  // Mesh geometry, buffering and address decoding.
  parameter int          DIMENSIONS      = 2,
  parameter int          MESH_X          = 2,
  parameter int          MESH_Y          = 2,
  parameter int          MESH_Z          = 1,
  parameter int          MESH_T          = 1,
  parameter int          CHANNELS        = 1,
  parameter int          BUFFER_SIZE_IN  = 4,
  parameter int          BUFFER_SIZE_OUT = 4,
  parameter int          ID_WIDTH        = 4,
  parameter logic [31:0] BASE_ADDR       = 32'h0000_0000
) (
  // AXI4 transfer and control signals.
  input  logic                aclk,
  input  logic                aresetn,
  output logic                irq,
  input  logic [ID_WIDTH-1:0] awid,
  input  logic [        31:0] awaddr,
  input  logic [         7:0] awlen,
  input  logic [         2:0] awsize,
  input  logic [         1:0] awburst,
  input  logic                awlock,
  input  logic [         3:0] awcache,
  input  logic [         2:0] awprot,
  input  logic [         3:0] awqos,
  input  logic [         3:0] awregion,
  input  logic                awvalid,
  output logic                awready,
  input  logic [        31:0] wdata,
  input  logic [         3:0] wstrb,
  input  logic                wlast,
  input  logic                wvalid,
  output logic                wready,
  output logic [ID_WIDTH-1:0] bid,
  output logic [         1:0] bresp,
  output logic                bvalid,
  input  logic                bready,
  input  logic [ID_WIDTH-1:0] arid,
  input  logic [        31:0] araddr,
  input  logic [         7:0] arlen,
  input  logic [         2:0] arsize,
  input  logic [         1:0] arburst,
  input  logic                arlock,
  input  logic [         3:0] arcache,
  input  logic [         2:0] arprot,
  input  logic [         3:0] arqos,
  input  logic [         3:0] arregion,
  input  logic                arvalid,
  output logic                arready,
  output logic [ID_WIDTH-1:0] rid,
  output logic [        31:0] rdata,
  output logic [         1:0] rresp,
  output logic                rlast,
  output logic                rvalid,
  input  logic                rready
);

  // Connect the AXI4 bus and interrupt signals.
  peripheral_noc_axi4 #(
    .DIMENSIONS     (DIMENSIONS),
    .MESH_X         (MESH_X),
    .MESH_Y         (MESH_Y),
    .MESH_Z         (MESH_Z),
    .MESH_T         (MESH_T),
    .CHANNELS       (CHANNELS),
    .BUFFER_SIZE_IN (BUFFER_SIZE_IN),
    .BUFFER_SIZE_OUT(BUFFER_SIZE_OUT),
    .ID_WIDTH       (ID_WIDTH),
    .BASE_ADDR      (BASE_ADDR)
  ) u_noc (
    .aclk    (aclk),
    .aresetn (aresetn),
    .irq     (irq),
    .awid    (awid),
    .awaddr  (awaddr),
    .awlen   (awlen),
    .awsize  (awsize),
    .awburst (awburst),
    .awlock  (awlock),
    .awcache (awcache),
    .awprot  (awprot),
    .awqos   (awqos),
    .awregion(awregion),
    .awvalid (awvalid),
    .awready (awready),
    .wdata   (wdata),
    .wstrb   (wstrb),
    .wlast   (wlast),
    .wvalid  (wvalid),
    .wready  (wready),
    .bid     (bid),
    .bresp   (bresp),
    .bvalid  (bvalid),
    .bready  (bready),
    .arid    (arid),
    .araddr  (araddr),
    .arlen   (arlen),
    .arsize  (arsize),
    .arburst (arburst),
    .arlock  (arlock),
    .arcache (arcache),
    .arprot  (arprot),
    .arqos   (arqos),
    .arregion(arregion),
    .arvalid (arvalid),
    .arready (arready),
    .rid     (rid),
    .rdata   (rdata),
    .rresp   (rresp),
    .rlast   (rlast),
    .rvalid  (rvalid),
    .rready  (rready)
  );

endmodule
