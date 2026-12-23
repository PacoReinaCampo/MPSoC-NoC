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
//              Classes BFM Design Template                                   //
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

import peripheral_apb4_pkg::*;

// Model the APB target and its register storage.
module peripheral_design #(
  // Bus width and target configuration.
  parameter MEM_DEPTH = 64
) (
  // Bus clock and active-low asynchronous reset.
  input logic pclk,
  input logic presetn,

  // Selection, transfer controls and write data.
  input logic [PADDR_SIZE-1:0] paddr,
  input logic [           2:0] pprot,
  input logic                  psel,
  input logic                  penable,
  input logic                  pwrite,
  input logic [PDATA_SIZE-1:0] pwdata,
  input logic [PSTRB_SIZE-1:0] pstrb,

  // Completion, read data and error indication.
  output logic                  pready,
  output logic [PDATA_SIZE-1:0] prdata,
  output logic                  pslverr
);

  // Bus model storage indexed by word address.
  logic [PDATA_SIZE-1:0] memory[0:MEM_DEPTH-1];

  // Word index and address range check.
  wire [5:0] word_idx = paddr[7:2];
  wire       addr_oob = (paddr[PADDR_SIZE-1:8] != '0);

  // Loop indices for clearing storage and applying byte enables.
  integer i;
  integer b;

  // Respond to APB accesses with active-low asynchronous reset.
  always @(posedge pclk or negedge presetn) begin : p_bus_response
    if (!presetn) begin
      for (i = 0; i < MEM_DEPTH; i = i + 1) begin
        memory[i] <= '0;
      end
      pready  <= 1'b0;
      prdata  <= '0;
      pslverr <= PSLVERR_OKAY;
    end else begin
      if (psel && !penable) begin
        // SETUP phase: prepare 0-wait-state response for ACCESS phase
        pready  <= 1'b1;
        pslverr <= addr_oob ? PSLVERR_ERROR : PSLVERR_OKAY;
        if (!pwrite) begin
          prdata <= addr_oob ? '0 : memory[word_idx];
        end
      end else if (psel && penable && pready) begin
        // ACCESS phase completes on this rising edge
        if (pwrite && !addr_oob) begin
          for (b = 0; b < PSTRB_SIZE; b = b + 1) begin
            if (pstrb[b]) begin
              memory[word_idx][8*b+:8] <= pwdata[8*b+:8];
            end
          end
        end
        pready  <= 1'b0;
        pslverr <= PSLVERR_OKAY;
      end else begin
        pready  <= 1'b0;
        pslverr <= PSLVERR_OKAY;
      end
    end
  end

endmodule
