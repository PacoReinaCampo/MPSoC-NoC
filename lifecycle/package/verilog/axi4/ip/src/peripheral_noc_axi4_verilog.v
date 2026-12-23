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
//              AMBA4 AXI4 Bus Interface                                      //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2018-2026 by the author(s)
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

// Map the packaged bus pins to the native NoC peripheral interface.
module peripheral_noc_axi4_verilog (
  // Clock and reset for this interface.
  input wire s_axi_aclk,
  input wire s_axi_aresetn,

  // Active-high level interrupt from any enabled receive mailbox
  output wire irq,

  // AXI4 Write Address Channel (AW)
  input  wire [ 3:0] s_axi_awid,
  input  wire [11:0] s_axi_awaddr,
  input  wire [ 7:0] s_axi_awlen,
  input  wire [ 2:0] s_axi_awsize,
  input  wire [ 1:0] s_axi_awburst,
  input  wire        s_axi_awlock,
  input  wire [ 3:0] s_axi_awcache,
  input  wire [ 2:0] s_axi_awprot,
  input  wire [ 3:0] s_axi_awqos,
  input  wire [ 3:0] s_axi_awregion,
  input  wire        s_axi_awvalid,
  output wire        s_axi_awready,

  // AXI4 Write Data Channel (W)
  input  wire [31:0] s_axi_wdata,
  input  wire [ 3:0] s_axi_wstrb,
  input  wire        s_axi_wlast,
  input  wire        s_axi_wvalid,
  output wire        s_axi_wready,

  // AXI4 Write Response Channel (B)
  output wire [3:0] s_axi_bid,
  output wire [1:0] s_axi_bresp,
  output wire       s_axi_bvalid,
  input  wire       s_axi_bready,

  // AXI4 Read Address Channel (AR)
  input  wire [ 3:0] s_axi_arid,
  input  wire [11:0] s_axi_araddr,
  input  wire [ 7:0] s_axi_arlen,
  input  wire [ 2:0] s_axi_arsize,
  input  wire [ 1:0] s_axi_arburst,
  input  wire        s_axi_arlock,
  input  wire [ 3:0] s_axi_arcache,
  input  wire [ 2:0] s_axi_arprot,
  input  wire [ 3:0] s_axi_arqos,
  input  wire [ 3:0] s_axi_arregion,
  input  wire        s_axi_arvalid,
  output wire        s_axi_arready,

  // AXI4 Read Data Channel (R)
  output wire [ 3:0] s_axi_rid,
  output wire [31:0] s_axi_rdata,
  output wire [ 1:0] s_axi_rresp,
  output wire        s_axi_rlast,
  output wire        s_axi_rvalid,
  input  wire        s_axi_rready
);

  // The AXI interconnect selects a 4 KB page. The NoC decodes local byte offsets.
  peripheral_noc_axi4 u_peripheral (
    .aclk    (s_axi_aclk),
    .aresetn (s_axi_aresetn),
    .irq     (irq),
    .awid    (s_axi_awid),
    .awaddr  ({20'b0, s_axi_awaddr}),
    .awlen   (s_axi_awlen),
    .awsize  (s_axi_awsize),
    .awburst (s_axi_awburst),
    .awlock  (s_axi_awlock),
    .awcache (s_axi_awcache),
    .awprot  (s_axi_awprot),
    .awqos   (s_axi_awqos),
    .awregion(s_axi_awregion),
    .awvalid (s_axi_awvalid),
    .awready (s_axi_awready),
    .wdata   (s_axi_wdata),
    .wstrb   (s_axi_wstrb),
    .wlast   (s_axi_wlast),
    .wvalid  (s_axi_wvalid),
    .wready  (s_axi_wready),
    .bid     (s_axi_bid),
    .bresp   (s_axi_bresp),
    .bvalid  (s_axi_bvalid),
    .bready  (s_axi_bready),
    .arid    (s_axi_arid),
    .araddr  ({20'b0, s_axi_araddr}),
    .arlen   (s_axi_arlen),
    .arsize  (s_axi_arsize),
    .arburst (s_axi_arburst),
    .arlock  (s_axi_arlock),
    .arcache (s_axi_arcache),
    .arprot  (s_axi_arprot),
    .arqos   (s_axi_arqos),
    .arregion(s_axi_arregion),
    .arvalid (s_axi_arvalid),
    .arready (s_axi_arready),
    .rid     (s_axi_rid),
    .rdata   (s_axi_rdata),
    .rresp   (s_axi_rresp),
    .rlast   (s_axi_rlast),
    .rvalid  (s_axi_rvalid),
    .rready  (s_axi_rready)
  );
endmodule
