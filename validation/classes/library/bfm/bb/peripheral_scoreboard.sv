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
//              Classes BFM Scoreboard Class                                  //
//              openMSP430 BackBone Bus Interface                             //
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

// Check completed transactions against expected values.
class peripheral_scoreboard;
  // Comparison count, mismatches and reference state.
  int compare_cnt;
  int errors;
  logic [15:0] golden[0:3];
  mailbox #(peripheral_transaction) monitor_to_scoreboard;

  // Initialize the scoreboard with its test resources.
  function new(input mailbox#(peripheral_transaction) monitor_to_scoreboard  /* Queue of observed transfers. */);
    this.monitor_to_scoreboard = monitor_to_scoreboard;
    compare_cnt                = 0;
    errors                     = 0;
    for (int i = 0; i < 4; i++) golden[i] = '0;
  endfunction

  // Compare observed transfers as they arrive.
  task run();
    // Current transfer and its sampled bus values.
    peripheral_transaction tr;
    forever begin
      monitor_to_scoreboard.get(tr);
      begin
        // Diagnostic text and address decoding state.
        string       msg;
        bit          selected;
        logic  [1:0] idx;
        selected = (tr.addr[BB_ADDR_WIDTH-1:2] == BB_BASE_ADDR[14:3]);
        idx      = tr.addr[1:0];
        if (tr.is_write) begin
          if (tr.rdata !== 16'h0000) begin
            msg = $sformatf("BB write at %h drove non-zero per_dout=%h", tr.addr, tr.rdata);
            errors++;
            $fatal(1, "%s", msg);
          end
          if (selected) begin
            if (tr.strb[0]) golden[idx][7:0] = tr.wdata[7:0];
            if (tr.strb[1]) golden[idx][15:8] = tr.wdata[15:8];
          end
        end else begin
          // Predicted register read value.
          logic [15:0] exp_val;
          exp_val = selected ? golden[idx] : 16'h0000;
          if (tr.rdata !== exp_val) begin
            msg = $sformatf("BB read mismatch at %h: got %h expected %h", tr.addr, tr.rdata, exp_val);
            errors++;
            $fatal(1, "%s", msg);
          end
        end
        compare_cnt++;
      end
    end
  endtask
endclass
