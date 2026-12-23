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
//              UVM BFM Scoreboard Class                                      //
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

// Check completed transactions against expected values.
class peripheral_uvm_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(peripheral_uvm_scoreboard)
  // Analysis endpoint for monitored transactions.
  uvm_analysis_imp #(peripheral_uvm_sequence_item, peripheral_uvm_scoreboard) item_collect_export;
  logic [31:0] golden[0:63];
  int compare_cnt;
  int errors;
  int expected_cnt;

  // Register the component with its parent.
  function new(input string name = "scoreboard",  // UVM instance name.
               input uvm_component parent = null);  // Enclosing UVM component.
    super.new(name, parent);
    item_collect_export = new("item_collect_export", this);
    compare_cnt         = 0;
    errors              = 0;
    expected_cnt        = 17;
    for (int i = 0; i < 64; i++) golden[i] = '0;
  endfunction

  // Compare an observed transaction with the reference model.
  function void write(input peripheral_uvm_sequence_item tr);  // Observed transaction.
    begin
      // Diagnostic text and address decoding state.
      string       msg;
      bit          oob;
      logic  [5:0] idx;
      oob = (tr.addr[31:8] != 24'h0);
      idx = tr.addr[7:2];
      if (tr.err !== oob) begin
        msg = $sformatf("AHB4 error flag mismatch at %h: got %b expected %b", tr.addr, tr.err, oob);
        errors++;
        `uvm_error("SCOREBOARD", msg);
      end else if (!oob) begin
        if (tr.is_write) begin
          for (int b = 0; b < 4; b++) begin
            if (tr.strb[b]) golden[idx][8*b+:8] = tr.wdata[8*b+:8];
          end
        end else begin
          if (tr.rdata !== golden[idx]) begin
            msg = $sformatf("AHB4 read mismatch at %h: got %h expected %h", tr.addr, tr.rdata, golden[idx]);
            errors++;
            `uvm_error("SCOREBOARD", msg);
          end
        end
      end
      compare_cnt++;
    end
  endfunction

  // Check the accumulated results after stimulus completes.
  function void check_phase(input uvm_phase phase  /* Check phase context. */);
    super.check_phase(phase);
    if (errors != 0 || compare_cnt != expected_cnt)
      `uvm_fatal(get_type_name(), $sformatf(
                 "UVM AHB4 check failed: compared=%0d expected=%0d errors=%0d", compare_cnt, expected_cnt, errors))
  endfunction

  // Report the final verification outcome.
  function void report_phase(input uvm_phase phase  /* Report phase context. */);
    super.report_phase(phase);
    $display("Peripheral uvm AHB4 template PASS (%0d transactions)", compare_cnt);
  endfunction
endclass
