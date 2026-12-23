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
//              TileLink TL-UL Bus Interface                                  //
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

import peripheral_tl_pkg::*;

// TileLink 1.8 TL-UL (Uncached Lightweight) Slave Template
module peripheral_design #(
  // Bus width and target configuration.
  parameter MEM_DEPTH = 64
) (
  // TileLink transfer and control signals.
  input logic clk,
  input logic rst_n,

  // Channel A (Master -> Slave)
  input  logic                       a_valid,
  output logic                       a_ready,
  input  logic [                2:0] a_opcode,
  input  logic [                2:0] a_param,
  input  logic [  TL_SIZE_WIDTH-1:0] a_size,
  input  logic [TL_SOURCE_WIDTH-1:0] a_source,
  input  logic [  TL_ADDR_WIDTH-1:0] a_address,
  input  logic [  TL_MASK_WIDTH-1:0] a_mask,
  input  logic [  TL_DATA_WIDTH-1:0] a_data,
  input  logic                       a_corrupt,

  // Channel D (Slave -> Master)
  output logic                       d_valid,
  input  logic                       d_ready,
  output logic [                2:0] d_opcode,
  output logic [                1:0] d_param,
  output logic [  TL_SIZE_WIDTH-1:0] d_size,
  output logic [TL_SOURCE_WIDTH-1:0] d_source,
  output logic                       d_sink,
  output logic                       d_denied,
  output logic [  TL_DATA_WIDTH-1:0] d_data,
  output logic                       d_corrupt
);

  // Bus model storage indexed by word address.
  logic [TL_DATA_WIDTH-1:0] memory[0:MEM_DEPTH-1];

  // Word index and address range check.
  wire [5:0] word_idx = a_address[7:2];
  wire       addr_oob = (a_address[TL_ADDR_WIDTH-1:8] != '0);

  // Loop indices for clearing storage and applying byte enables.
  integer i;
  integer b;

  // Ready for a new request when no response is pending (no combinational loop)
  assign a_ready = !d_valid;

  // Hold the response until accepted and clear it on active-low reset.
  always @(posedge clk or negedge rst_n) begin : p_bus_response
    if (!rst_n) begin
      for (i = 0; i < MEM_DEPTH; i = i + 1) begin
        memory[i] <= '0;
      end
      d_valid   <= 1'b0;
      d_opcode  <= OPCODE_TL_D_ACCESS_ACK;
      d_param   <= 2'b00;
      d_size    <= '0;
      d_source  <= '0;
      d_sink    <= 1'b0;
      d_denied  <= 1'b0;
      d_data    <= '0;
      d_corrupt <= 1'b0;
    end else begin
      if (d_valid && d_ready) begin
        d_valid <= 1'b0;
      end

      if (a_valid && a_ready) begin
        d_valid  <= 1'b1;
        d_param  <= 2'b00;
        d_size   <= a_size;
        d_source <= a_source;
        d_sink   <= 1'b0;

        case (a_opcode)
          OPCODE_TL_A_PUT_FULL_DATA, OPCODE_TL_A_PUT_PARTIAL_DATA: begin
            d_opcode  <= OPCODE_TL_D_ACCESS_ACK;
            d_data    <= '0;
            d_corrupt <= 1'b0;
            if (addr_oob || a_corrupt) begin
              d_denied <= 1'b1;
            end else begin
              d_denied <= 1'b0;
              for (b = 0; b < TL_MASK_WIDTH; b = b + 1) begin
                if (a_mask[b]) begin
                  memory[word_idx][8*b+:8] <= a_data[8*b+:8];
                end
              end
            end
          end

          OPCODE_TL_A_GET: begin
            d_opcode <= OPCODE_TL_D_ACCESS_ACK_DATA;
            if (addr_oob) begin
              d_denied  <= 1'b1;
              d_corrupt <= 1'b1;
              d_data    <= '0;
            end else begin
              d_denied  <= 1'b0;
              d_corrupt <= 1'b0;
              d_data    <= memory[word_idx];
            end
          end

          default: begin
            d_opcode  <= OPCODE_TL_D_ACCESS_ACK;
            d_denied  <= 1'b1;
            d_corrupt <= 1'b0;
            d_data    <= '0;
          end
        endcase
      end
    end
  end

endmodule
