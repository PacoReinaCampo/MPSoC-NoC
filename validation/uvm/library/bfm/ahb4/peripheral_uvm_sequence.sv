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
//              UVM BFM Sequence Class                                        //
//              AMBA4 AHB-Lite Bus Interface                                  //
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

// Build the test stimulus in issue order.
class peripheral_uvm_sequence extends uvm_sequence #(peripheral_uvm_sequence_item);
  `uvm_object_utils(peripheral_uvm_sequence)
  // Number of stimulus iterations.
  int count = 8;

  // Initialize the UVM object identity.
  function new(input string name = "peripheral_uvm_sequence"  /* UVM instance name. */);
    super.new(name);
  endfunction

  // Submit requests to the sequencer in test order.
  task body();
    // Write request and associated sequence data.
    peripheral_uvm_sequence_item wr_item;
    peripheral_uvm_sequence_item rd_item;
    for (int i = 0; i < count; i++) begin
      wr_item = peripheral_uvm_sequence_item::type_id::create("wr_item");
      start_item(wr_item);
      if (!wr_item.randomize()) `uvm_fatal(get_type_name(), "Randomization failed")
      wr_item.is_write = 1'b1;
      wr_item.strb     = (i == 0) ? 4'b1111 : ((i == 1) ? 4'b0011 : 4'b1111);
      finish_item(wr_item);

      rd_item = peripheral_uvm_sequence_item::type_id::create("rd_item");
      start_item(rd_item);
      rd_item.addr     = wr_item.addr;
      rd_item.wdata    = '0;
      rd_item.strb     = 4'b1111;
      rd_item.is_write = 1'b0;
      finish_item(rd_item);
    end

    // Out-of-range / unselected check
    rd_item = peripheral_uvm_sequence_item::type_id::create("oob_item");
    start_item(rd_item);
    rd_item.addr     = 32'h0000_0400;
    rd_item.wdata    = '0;
    rd_item.strb     = 4'b1111;
    rd_item.is_write = 1'b0;
    finish_item(rd_item);
  endtask
endclass
