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
//              AMBA4 APB4 Bus Interface                                      //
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

  // Initialize the driver with its test resources.
  function new(input mailbox#(peripheral_transaction) generator_to_driver,  // Queue of generated requests.
               input virtual peripheral_design_if vif);  // Shared test interface.
    this.generator_to_driver = generator_to_driver;
    this.vif                 = vif;
  endfunction

  // Consume requests and drive the transfer signals.
  task run();
    // Current transfer and its sampled bus values.
    peripheral_transaction tr;
    forever begin
      generator_to_driver.get(tr);
      // APB4 SETUP Phase
      @(negedge vif.pclk);
      vif.psel    = 1'b1;
      vif.penable = 1'b0;
      vif.paddr   = tr.addr;
      vif.pwrite  = tr.is_write;
      vif.pwdata  = tr.wdata;
      vif.pstrb   = tr.is_write ? tr.strb : 4'h0;
      @(posedge vif.pclk);
      // APB4 ACCESS Phase
      @(negedge vif.pclk);
      vif.penable = 1'b1;
      do @(posedge vif.pclk); while (vif.pready !== 1'b1);
      @(negedge vif.pclk);
      vif.psel    = 1'b0;
      vif.penable = 1'b0;
      vif.pwrite  = 1'b0;
      vif.pstrb   = 4'h0;
      repeat (tr.wait_cycles) @(posedge vif.pclk);
    end
  endtask
endclass
