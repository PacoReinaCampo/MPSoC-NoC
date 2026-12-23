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
//              Classes PERIPHERAL Driver Class                               //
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

// Drive transactions on the test interface.
class peripheral_driver;
  // Interface handle for transaction-level access.
  virtual peripheral_design_if vif;
  mailbox #(peripheral_transaction) generator_to_driver;
  logic [3:0] next_id;

  // Initialize the driver with its test resources.
  function new(input mailbox#(peripheral_transaction) generator_to_driver,  // Queue of generated requests.
               input virtual peripheral_design_if vif);  // Shared test interface.
    this.generator_to_driver = generator_to_driver;
    this.vif                 = vif;
    this.next_id             = 4'h1;
  endfunction

  // Consume requests and drive the transfer signals.
  task run();
    // Current transfer and its sampled bus values.
    peripheral_transaction tr;
    forever begin
      generator_to_driver.get(tr);
      if (tr.is_write) begin
        // Track address and data acceptance independently.
        bit aw_done;
        bit w_done;
        @(negedge vif.aclk);
        vif.awid    = next_id;
        vif.awaddr  = tr.addr;
        vif.awlen   = 8'h0;
        vif.awsize  = AXI_BURST_SIZE_WORD;
        vif.awburst = AXI_BURST_TYPE_INCR;
        vif.awvalid = 1'b1;
        vif.wdata   = tr.wdata;
        vif.wstrb   = tr.strb;
        vif.wlast   = 1'b1;
        vif.wvalid  = 1'b1;
        aw_done     = 1'b0;
        w_done      = 1'b0;
        while (!aw_done || !w_done) begin
          @(posedge vif.aclk);
          if (vif.awvalid && vif.awready) aw_done = 1'b1;
          if (vif.wvalid && vif.wready) w_done = 1'b1;
          @(negedge vif.aclk);
          if (aw_done) vif.awvalid = 1'b0;
          if (w_done) vif.wvalid = 1'b0;
        end
        vif.bready = 1'b1;
        do @(posedge vif.aclk); while (!vif.bvalid);
        @(negedge vif.aclk);
        vif.bready = 1'b0;
      end else begin
        @(negedge vif.aclk);
        vif.arid    = next_id;
        vif.araddr  = tr.addr;
        vif.arlen   = 8'h0;
        vif.arsize  = AXI_BURST_SIZE_WORD;
        vif.arburst = AXI_BURST_TYPE_INCR;
        vif.arvalid = 1'b1;
        do @(posedge vif.aclk); while (!vif.arready);
        @(negedge vif.aclk);
        vif.arvalid = 1'b0;
        vif.rready  = 1'b1;
        do @(posedge vif.aclk); while (!vif.rvalid);
        @(negedge vif.aclk);
        vif.rready = 1'b0;
      end
      next_id = next_id + 4'h1;
      repeat (tr.wait_cycles) @(posedge vif.aclk);
    end
  endtask
endclass
