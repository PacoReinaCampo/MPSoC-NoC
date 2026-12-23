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
//              Classes BFM Generator Class                                   //
//              AMBA4 APB4 Bus Interface                                      //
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

// Construct the stimulus transactions.
class peripheral_generator;
  // Number of stimulus iterations.
  int count;
  mailbox #(peripheral_transaction) generator_to_driver;

  // Initialize the generator with its test resources.
  function new(input mailbox#(peripheral_transaction) generator_to_driver  /* Queue of generated requests. */);
    this.generator_to_driver = generator_to_driver;
  endfunction

  // Produce the directed and randomized stimulus.
  task run();
    // Generated write and associated transaction data.
    peripheral_transaction wr_tr;
    peripheral_transaction rd_tr;
    // Directed + constrained-random write/read pairs
    for (int i = 0; i < count; i++) begin
      wr_tr = new();
      if (!wr_tr.randomize()) $fatal(1, "Randomization failed");
      wr_tr.is_write = 1'b1;
      wr_tr.strb     = (i == 0) ? 4'b1111 : ((i == 1) ? 4'b0101 : 4'b1111);
      generator_to_driver.put(wr_tr);

      rd_tr          = new();
      rd_tr.addr     = wr_tr.addr;
      rd_tr.wdata    = '0;
      rd_tr.strb     = 4'b1111;
      rd_tr.is_write = 1'b0;
      generator_to_driver.put(rd_tr);
    end
    // Out-of-range / unselected check
    rd_tr          = new();
    rd_tr.addr     = 32'h0000_0400;
    rd_tr.wdata    = '0;
    rd_tr.strb     = 4'b1111;
    rd_tr.is_write = 1'b0;
    generator_to_driver.put(rd_tr);
  endtask
endclass
