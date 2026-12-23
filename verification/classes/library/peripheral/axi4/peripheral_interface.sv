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
//              Classes PERIPHERAL Design Interface                           //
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

// Bundle AXI4 requests and responses for the test environment.
interface peripheral_design_if #(
  // Bus width and target configuration.
  parameter int ID_WIDTH = 4
) (
  // Clock for the AXI4 transfer interface.
  input logic aclk
);
  // AXI4 reset, request and response signals.
  logic                aresetn;
  logic                irq;
  logic [ID_WIDTH-1:0] awid;
  logic [        31:0] awaddr;
  logic [         7:0] awlen;
  logic [         2:0] awsize;
  logic [         1:0] awburst;
  logic                awlock;
  logic [         3:0] awcache;
  logic [         2:0] awprot;
  logic [         3:0] awqos;
  logic [         3:0] awregion;
  logic                awvalid;
  logic                awready;
  logic [        31:0] wdata;
  logic [         3:0] wstrb;
  logic                wlast;
  logic                wvalid;
  logic                wready;
  logic [ID_WIDTH-1:0] bid;
  logic [         1:0] bresp;
  logic                bvalid;
  logic                bready;
  logic [ID_WIDTH-1:0] arid;
  logic [        31:0] araddr;
  logic [         7:0] arlen;
  logic [         2:0] arsize;
  logic [         1:0] arburst;
  logic                arlock;
  logic [         3:0] arcache;
  logic [         2:0] arprot;
  logic [         3:0] arqos;
  logic [         3:0] arregion;
  logic                arvalid;
  logic                arready;
  logic [ID_WIDTH-1:0] rid;
  logic [        31:0] rdata;
  logic [         1:0] rresp;
  logic                rlast;
  logic                rvalid;
  logic                rready;
endinterface
