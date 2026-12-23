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
//              UVM PERIPHERAL Scoreboard                                     //
//              BackBone (openMSP430 16-bit) Bus Interface                    //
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

// Check completed transactions against expected values.
class peripheral_uvm_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(peripheral_uvm_scoreboard)

  // Tile address range for register access.
  localparam logic [31:0] BASE_ADDR = 32'h0000_0180;
  localparam int NODES = 4;

  // Analysis endpoint for monitored transactions.
  uvm_analysis_imp #(peripheral_uvm_sequence_item, peripheral_uvm_scoreboard)        item_collect_export;
  int                                                                                compare_cnt;
  int                                                                                expected_cnt;
  int                                                                                errors;
  logic                                                                       [31:0] tx_data             [0:NODES-1];
  logic                                                                       [31:0] tx_dest             [0:NODES-1];
  logic                                                                              irq_en              [0:NODES-1];
  logic                                                                              rx_valid            [0:NODES-1];
  logic                                                                       [31:0] rx_source           [0:NODES-1];
  logic                                                                       [31:0] rx_data             [0:NODES-1];
  logic                                                                       [15:0] rx_high             [0:NODES-1];

  // Register the component with its parent.
  function new(input string name = "scoreboard",  // UVM instance name.
               input uvm_component parent = null);  // Enclosing UVM component.
    super.new(name, parent);
    item_collect_export = new("item_collect_export", this);
    compare_cnt         = 0;
    expected_cnt        = 0;
    errors              = 0;
    for (int i = 0; i < NODES; i++) begin
      tx_data[i]   = 32'h0;
      tx_dest[i]   = 32'h0;
      irq_en[i]    = 1'b0;
      rx_valid[i]  = 1'b0;
      rx_source[i] = 32'h0;
      rx_data[i]   = 32'h0;
      rx_high[i]   = 16'h0;
    end
  endfunction

  // Combine pending receive events from tiles with interrupts enabled.
  function bit calc_irq();
    // Accumulate the enabled interrupt sources.
    bit res = 1'b0;
    for (int i = 0; i < NODES; i++) res |= (rx_valid[i] & irq_en[i]);
    return res;
  endfunction

  // Compare an observed transaction with the reference model.
  function void write(input peripheral_uvm_sequence_item tr  /* Observed transaction. */);
    // Decode the tile and register before predicting the response.
    logic [31:0] rel;
    bit          in_win;
    int          tile;
    logic [ 2:0] reg_id;
    logic        hi_half;
    logic [15:0] exp_r16;
    logic [31:0] full_word;

    rel     = tr.addr - BASE_ADDR;
    in_win  = (tr.addr >= BASE_ADDR) && (rel < (NODES * 32));
    tile    = int'(rel[31:5]);
    reg_id  = rel[4:2];
    hi_half = rel[1];

    if (!in_win) begin
      if (!tr.is_write && tr.rdata[15:0] !== 16'h0000) begin
        errors++;
        `uvm_error("SCOREBOARD", $sformatf("BB OOB read expected 0x0000, got %h", tr.rdata[15:0]))
      end
    end else if (tr.is_write) begin
      case (reg_id)
        3'd0: begin
          if (!hi_half) begin
            if (tr.strb[0]) tx_data[tile][7:0] = tr.wdata[7:0];
            if (tr.strb[1]) tx_data[tile][15:8] = tr.wdata[15:8];
          end else begin
            if (tr.strb[0]) tx_data[tile][23:16] = tr.wdata[7:0];
            if (tr.strb[1]) tx_data[tile][31:24] = tr.wdata[15:8];
          end
        end
        3'd1: begin
          if (!hi_half && tr.strb[0] && (tr.wdata[7:0] < NODES)) tx_dest[tile] = {24'h0, tr.wdata[7:0]};
        end
        3'd2: begin
          if (!hi_half && tr.strb[0] && tr.wdata[0]) begin
            // Destination selected by the transmit register.
            int dst = int'(tx_dest[tile]);
            rx_valid[dst]  = 1'b1;
            rx_source[dst] = tile[31:0];
            rx_data[dst]   = tx_data[tile];
          end
        end
        3'd6: begin
          if (!hi_half && tr.strb[0]) irq_en[tile] = tr.wdata[0];
        end
        default: ;
      endcase
    end else begin
      case (reg_id)
        3'd0:    full_word = tx_data[tile];
        3'd1:    full_word = tx_dest[tile];
        3'd3: begin
          if (!hi_half) begin
            full_word      = rx_data[tile];
            rx_high[tile]  = rx_data[tile][31:16];
            rx_valid[tile] = 1'b0;
          end else begin
            full_word = {rx_high[tile], 16'h0};
          end
        end
        3'd4:    full_word = rx_source[tile];
        3'd5:    full_word = {30'h0, rx_valid[tile], 1'b1};
        3'd6:    full_word = {31'h0, irq_en[tile]};
        3'd7:    full_word = {4'd0, 4'd0, 8'd2, 8'd2, tile[7:0]};
        default: full_word = 32'h0;
      endcase
      exp_r16 = hi_half ? full_word[31:16] : full_word[15:0];
      if (tr.rdata[15:0] !== exp_r16) begin
        errors++;
        `uvm_error("SCOREBOARD", $sformatf("BB read mismatch at %h: got %h exp %h", tr.addr, tr.rdata[15:0], exp_r16))
      end
    end

    if (!(in_win && tr.is_write && reg_id == 3'd2)) begin
      if (tr.irq !== calc_irq()) begin
        errors++;
        `uvm_error("SCOREBOARD", $sformatf("BB IRQ mismatch at %h: got %b exp %b", tr.addr, tr.irq, calc_irq()))
      end
    end
    compare_cnt++;
  endfunction

  // Check the accumulated results after stimulus completes.
  function void check_phase(input uvm_phase phase  /* Check phase context. */);
    super.check_phase(phase);
    if (errors != 0 || compare_cnt != expected_cnt)
      `uvm_fatal(get_type_name(), $sformatf(
                 "UVM BB NoC check failed: compared=%0d expected=%0d errors=%0d", compare_cnt, expected_cnt, errors))
  endfunction

  // Report the final verification outcome.
  function void report_phase(input uvm_phase phase  /* Report phase context. */);
    super.report_phase(phase);
    $display("Peripheral uvm BB NoC PASS (%0d transactions)", compare_cnt);
  endfunction
endclass
