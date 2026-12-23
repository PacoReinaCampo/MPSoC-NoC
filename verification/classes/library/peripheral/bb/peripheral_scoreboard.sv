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
//              Classes PERIPHERAL Scoreboard Class                           //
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
class peripheral_scoreboard;
  // Tile address range for register access.
  localparam logic [31:0] BASE_ADDR = 32'h0000_0180;
  localparam int NODES = 4;

  // Comparison count, mismatches and reference state.
  int                                      compare_cnt;
  int                                      errors;
  logic                             [31:0] tx_data               [0:NODES-1];
  logic                             [31:0] tx_dest               [0:NODES-1];
  logic                                    irq_en                [0:NODES-1];
  logic                                    rx_valid              [0:NODES-1];
  logic                             [31:0] rx_source             [0:NODES-1];
  logic                             [31:0] rx_data               [0:NODES-1];
  logic                             [15:0] rx_high               [0:NODES-1];
  mailbox #(peripheral_transaction)        monitor_to_scoreboard;

  // Initialize the scoreboard with its test resources.
  function new(input mailbox#(peripheral_transaction) monitor_to_scoreboard  /* Queue of observed transfers. */);
    this.monitor_to_scoreboard = monitor_to_scoreboard;
    compare_cnt                = 0;
    errors                     = 0;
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

  // Compare observed transfers as they arrive.
  task run();
    // Current transfer and its sampled bus values.
    peripheral_transaction tr;
    forever begin
      monitor_to_scoreboard.get(tr);
      begin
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
            $fatal(1, "BB OOB read expected 0x0000, got %h", tr.rdata[15:0]);
          end
        end else if (tr.is_write) begin
          case (reg_id)
            3'd0: begin  // REG_TX_DATA
              if (!hi_half) begin
                if (tr.strb[0]) tx_data[tile][7:0] = tr.wdata[7:0];
                if (tr.strb[1]) tx_data[tile][15:8] = tr.wdata[15:8];
              end else begin
                if (tr.strb[0]) tx_data[tile][23:16] = tr.wdata[7:0];
                if (tr.strb[1]) tx_data[tile][31:24] = tr.wdata[15:8];
              end
            end
            3'd1: begin  // REG_TX_DEST
              if (!hi_half && tr.strb[0] && (tr.wdata[7:0] < NODES)) begin
                tx_dest[tile] = {24'h0, tr.wdata[7:0]};
              end
            end
            3'd2: begin  // REG_COMMAND
              if (!hi_half && tr.strb[0] && tr.wdata[0]) begin
                // Destination selected by the transmit register.
                int dst = int'(tx_dest[tile]);
                rx_valid[dst]  = 1'b1;
                rx_source[dst] = tile[31:0];
                rx_data[dst]   = tx_data[tile];
              end
            end
            3'd6: begin  // REG_IRQ_ENABLE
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
            $fatal(1, "BB read mismatch at %h: got %h exp %h", tr.addr, tr.rdata[15:0], exp_r16);
          end
        end

        if (!(in_win && tr.is_write && reg_id == 3'd2)) begin
          if (tr.irq !== calc_irq()) begin
            errors++;
            $fatal(1, "BB IRQ mismatch at %h: got %b exp %b", tr.addr, tr.irq, calc_irq());
          end
        end
        compare_cnt++;
      end
    end
  endtask
endclass
