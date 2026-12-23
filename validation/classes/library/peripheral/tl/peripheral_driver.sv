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
//              TileLink (TL-UL) Bus Interface                                //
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
  logic [3:0] next_src;

  // Initialize the driver with its test resources.
  function new(input mailbox#(peripheral_transaction) generator_to_driver,  // Queue of generated requests.
               input virtual peripheral_design_if vif);  // Shared test interface.
    this.generator_to_driver = generator_to_driver;
    this.vif                 = vif;
    this.next_src            = 4'h1;
  endfunction

  // Consume requests and drive the transfer signals.
  task run();
    // Current transfer and its sampled bus values.
    peripheral_transaction tr;
    forever begin
      generator_to_driver.get(tr);
      @(negedge vif.clk);
      vif.a_valid = 1'b1;
      vif.a_opcode = tr.is_write ? ((tr.strb == 4'hF) ? OPCODE_TL_A_PUT_FULL_DATA : OPCODE_TL_A_PUT_PARTIAL_DATA) :
        OPCODE_TL_A_GET;
      vif.a_param = 3'd0;
      vif.a_size = 3'd2;
      vif.a_source = next_src;
      vif.a_address = tr.addr;
      vif.a_mask = tr.is_write ? tr.strb : 4'hF;
      vif.a_data = tr.wdata;
      vif.a_corrupt = 1'b0;
      do @(posedge vif.clk); while (!vif.a_ready);
      @(negedge vif.clk);
      vif.a_valid = 1'b0;
      vif.d_ready = 1'b1;
      do @(posedge vif.clk); while (!vif.d_valid);
      @(negedge vif.clk);
      vif.d_ready = 1'b0;
      next_src    = next_src + 4'h1;
      repeat (tr.wait_cycles) @(posedge vif.clk);
    end
  endtask
endclass
