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
//              Tasks BFM Design Template                                     //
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

import peripheral_ahb4_pkg::*;

// Model the AHB-Lite target and its register storage.
module peripheral_design #(
  // Bus width and target configuration.
  parameter HADDR_WIDTH = 32,
  parameter HDATA_WIDTH = 32,
  parameter MEM_DEPTH   = 64
) (
  // Bus clock and active-low asynchronous reset.
  input logic hclk,
  input logic hresetn,

  // Address phase controls and write data.
  input logic                   hsel,
  input logic [HADDR_WIDTH-1:0] haddr,
  input logic [            1:0] htrans,
  input logic                   hwrite,
  input logic [            2:0] hsize,
  input logic [            2:0] hburst,
  input logic [            3:0] hprot,
  input logic                   hmastlock,
  input logic [HDATA_WIDTH-1:0] hwdata,
  input logic                   hready,

  // Completion, status and read response.
  output logic                   hreadyout,
  output logic                   hresp,
  output logic [HDATA_WIDTH-1:0] hrdata
);

  // Bus model storage indexed by word address.
  logic [HDATA_WIDTH-1:0] memory[0:MEM_DEPTH-1];

  // Saved address phase and error response state.
  logic                   active_q;
  logic                   write_q;
  logic [HADDR_WIDTH-1:0] addr_q;
  logic [            2:0] size_q;
  logic                   err_phase_q;

  // Address phase qualification and word selection.
  wire       addr_req;
  wire       addr_oob;
  wire [5:0] word_idx_in;
  wire [5:0] word_idx_q;

  // Index for clearing the target memory.
  integer i;

  assign addr_req    = hsel && hready && (htrans == HTRANS_NONSEQ || htrans == HTRANS_SEQ);
  assign addr_oob    = (haddr[HADDR_WIDTH-1:8] != '0);
  assign word_idx_in = haddr[7:2];
  assign word_idx_q  = addr_q[7:2];

  // Latch address phases and extend error responses across two cycles.
  always @(posedge hclk or negedge hresetn) begin : p_bus_response
    if (!hresetn) begin
      for (i = 0; i < MEM_DEPTH; i = i + 1) begin
        memory[i] <= '0;
      end
      active_q    <= 1'b0;
      write_q     <= 1'b0;
      addr_q      <= '0;
      size_q      <= HSIZE_WORD;
      err_phase_q <= 1'b0;
      hreadyout   <= 1'b1;
      hresp       <= HRESP_OKAY;
      hrdata      <= '0;
    end else begin
      // Two-cycle AHB-Lite error response second beat
      if (err_phase_q) begin
        err_phase_q <= 1'b0;
        hreadyout   <= 1'b1;
        hresp       <= HRESP_ERROR;
        active_q    <= 1'b0;
      end else begin
        // Complete previous data phase if it was a valid write
        if (active_q && write_q && hready) begin
          case (size_q)
            HSIZE_BYTE: begin
              case (addr_q[1:0])
                2'b00: memory[word_idx_q][7:0] <= hwdata[7:0];
                2'b01: memory[word_idx_q][15:8] <= hwdata[15:8];
                2'b10: memory[word_idx_q][23:16] <= hwdata[23:16];
                2'b11: memory[word_idx_q][31:24] <= hwdata[31:24];
              endcase
            end
            HSIZE_HWORD: begin
              if (addr_q[1]) begin
                memory[word_idx_q][31:16] <= hwdata[31:16];
              end else begin
                memory[word_idx_q][15:0] <= hwdata[15:0];
              end
            end
            default: begin
              memory[word_idx_q] <= hwdata;
            end
          endcase
        end

        // Capture next address phase
        if (addr_req) begin
          if (addr_oob) begin
            // First cycle of two-cycle AHB-Lite ERROR response
            err_phase_q <= 1'b1;
            hreadyout   <= 1'b0;
            hresp       <= HRESP_ERROR;
            active_q    <= 1'b0;
            hrdata      <= '0;
          end else begin
            hreadyout <= 1'b1;
            hresp     <= HRESP_OKAY;
            active_q  <= 1'b1;
            write_q   <= hwrite;
            addr_q    <= haddr;
            size_q    <= hsize;
            if (!hwrite) begin
              // Forward write-to-read same-address hazard in pipelined AHB
              if (active_q && write_q && hready && (word_idx_q == word_idx_in)) begin
                hrdata <= hwdata;
              end else begin
                hrdata <= memory[word_idx_in];
              end
            end
          end
        end else if (hready) begin
          active_q  <= 1'b0;
          hreadyout <= 1'b1;
          hresp     <= HRESP_OKAY;
        end
      end
    end
  end

endmodule
