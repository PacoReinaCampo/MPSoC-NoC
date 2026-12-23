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
//              Classes BFM Monitor Class                                     //
//              AMBA4 AXI4 Bus Interface                                      //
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

// Capture accepted transfers for checking.
class peripheral_monitor;
  // Interface handle for transaction-level access.
  virtual peripheral_design_if vif;
  mailbox #(peripheral_transaction) monitor_to_scoreboard;

  // Initialize the monitor with its test resources.
  function new(input mailbox#(peripheral_transaction) monitor_to_scoreboard,  // Queue of observed transfers.
               input virtual peripheral_design_if vif);  // Shared test interface.
    this.monitor_to_scoreboard = monitor_to_scoreboard;
    this.vif                   = vif;
  endfunction

  // Sample transactions and forward them for comparison.
  task run();
    // Transaction reconstructed from the interface.
    peripheral_transaction obs;
    forever begin
      @(posedge vif.aclk);
      if (vif.aresetn) begin
        if (vif.awvalid && vif.awready) begin
          // Retain request fields until the response is sampled.
          logic [31:0] cap_addr;
          logic [31:0] cap_wdata;
          logic [ 3:0] cap_wstrb;
          cap_addr = vif.awaddr;
          @(posedge vif.aclk);
          while (!(vif.wvalid && vif.wready)) @(posedge vif.aclk);
          cap_wdata = vif.wdata;
          cap_wstrb = vif.wstrb;
          @(posedge vif.aclk);
          while (!(vif.bvalid && vif.bready)) @(posedge vif.aclk);
          obs          = new();
          obs.addr     = cap_addr;
          obs.is_write = 1'b1;
          obs.strb     = cap_wstrb;
          obs.wdata    = cap_wdata;
          obs.rdata    = 32'h0;
          obs.err      = (vif.bresp != AXI_RESPONSE_OKAY);
          monitor_to_scoreboard.put(obs);
        end else if (vif.arvalid && vif.arready) begin
          // Retain request fields until the response is sampled.
          logic [31:0] cap_addr;
          cap_addr = vif.araddr;
          @(posedge vif.aclk);
          while (!(vif.rvalid && vif.rready)) @(posedge vif.aclk);
          obs          = new();
          obs.addr     = cap_addr;
          obs.is_write = 1'b0;
          obs.strb     = 4'b1111;
          obs.wdata    = 32'h0;
          obs.rdata    = vif.rdata;
          obs.err      = (vif.rresp != AXI_RESPONSE_OKAY);
          monitor_to_scoreboard.put(obs);
        end
      end
    end
  endtask
endclass
