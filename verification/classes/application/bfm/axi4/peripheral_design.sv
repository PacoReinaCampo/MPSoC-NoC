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
//              AMBA4 AXI4 Bus Interface                                      //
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

import peripheral_axi4_pkg::*;

// Model the AXI4 target and its register storage.
module peripheral_design #(
  // Bus width and target configuration.
  parameter ID_WIDTH   = 4,
  parameter ADDR_WIDTH = 32,
  parameter DATA_WIDTH = 32,
  parameter STRB_WIDTH = DATA_WIDTH / 8,
  parameter MEM_DEPTH  = 64
) (
  // Global Signals
  input logic aclk,
  input logic aresetn,

  // Write Address Channel (AXI4)
  input  logic [  ID_WIDTH-1:0] awid,
  input  logic [ADDR_WIDTH-1:0] awaddr,
  input  logic [           7:0] awlen,
  input  logic [           2:0] awsize,
  input  logic [           1:0] awburst,
  input  logic                  awlock,
  input  logic [           3:0] awcache,
  input  logic [           2:0] awprot,
  input  logic [           3:0] awqos,
  input  logic [           3:0] awregion,
  input  logic                  awvalid,
  output logic                  awready,

  // Write Data Channel (AXI4: no WID)
  input  logic [DATA_WIDTH-1:0] wdata,
  input  logic [STRB_WIDTH-1:0] wstrb,
  input  logic                  wlast,
  input  logic                  wvalid,
  output logic                  wready,

  // Write Response Channel
  output logic [ID_WIDTH-1:0] bid,
  output logic [         1:0] bresp,
  output logic                bvalid,
  input  logic                bready,

  // Read Address Channel (AXI4)
  input  logic [  ID_WIDTH-1:0] arid,
  input  logic [ADDR_WIDTH-1:0] araddr,
  input  logic [           7:0] arlen,
  input  logic [           2:0] arsize,
  input  logic [           1:0] arburst,
  input  logic                  arlock,
  input  logic [           3:0] arcache,
  input  logic [           2:0] arprot,
  input  logic [           3:0] arqos,
  input  logic [           3:0] arregion,
  input  logic                  arvalid,
  output logic                  arready,

  // Read Data Channel
  output logic [  ID_WIDTH-1:0] rid,
  output logic [DATA_WIDTH-1:0] rdata,
  output logic [           1:0] rresp,
  output logic                  rlast,
  output logic                  rvalid,
  input  logic                  rready
);

  // Write channel state encodings.
  localparam [1:0] STATE_WRITE_IDLE = 2'b00;
  localparam [1:0] STATE_WRITE_DATA = 2'b01;
  localparam [1:0] STATE_WRITE_RESP = 2'b10;

  // Read channel state encodings.
  localparam [0:0] STATE_READ_IDLE = 1'b0;
  localparam [0:0] STATE_READ_DATA = 1'b1;

  // Bus model storage indexed by word address.
  logic [DATA_WIDTH-1:0] memory[0:MEM_DEPTH-1];

  // Write channel state
  logic [           1:0] w_state;
  logic [  ID_WIDTH-1:0] w_id_q;
  logic [ADDR_WIDTH-1:0] w_addr_q;
  logic [           7:0] w_len_q;
  logic [           7:0] w_cnt_q;
  logic [           1:0] w_burst_q;
  logic                  w_err_q;

  // Read channel state
  logic                  r_state;
  logic [  ID_WIDTH-1:0] r_id_q;
  logic [ADDR_WIDTH-1:0] r_addr_q;
  logic [           7:0] r_len_q;
  logic [           7:0] r_cnt_q;
  logic [           1:0] r_burst_q;

  // Loop indices for clearing storage and applying byte enables.
  integer                  i;
  integer                  b;
  // Increment by one word only for an incrementing burst.
  wire    [ADDR_WIDTH-1:0] r_next_addr = (r_burst_q == AXI_BURST_TYPE_INCR) ? (r_addr_q + 32'd4) : r_addr_q;

  assign awready = (w_state == STATE_WRITE_IDLE);
  assign wready  = (w_state == STATE_WRITE_DATA);
  assign arready = (r_state == STATE_READ_IDLE);

  // Capture write bursts and hold the response until accepted.
  always @(posedge aclk or negedge aresetn) begin : p_write_channel
    if (!aresetn) begin
      for (i = 0; i < MEM_DEPTH; i = i + 1) begin
        memory[i] <= '0;
      end
      w_state   <= STATE_WRITE_IDLE;
      w_id_q    <= '0;
      w_addr_q  <= '0;
      w_len_q   <= '0;
      w_cnt_q   <= '0;
      w_burst_q <= AXI_BURST_TYPE_INCR;
      w_err_q   <= 1'b0;
      bid       <= '0;
      bresp     <= AXI_RESPONSE_OKAY;
      bvalid    <= 1'b0;
    end else begin
      case (w_state)
        STATE_WRITE_IDLE: begin
          bvalid <= 1'b0;
          if (awvalid && awready) begin
            w_id_q    <= awid;
            w_addr_q  <= awaddr;
            w_len_q   <= awlen;
            w_cnt_q   <= 8'd0;
            w_burst_q <= awburst;
            w_err_q   <= (awaddr[ADDR_WIDTH-1:8] != '0);
            w_state   <= STATE_WRITE_DATA;
          end
        end

        STATE_WRITE_DATA: begin
          if (wvalid && wready) begin
            if (w_addr_q[ADDR_WIDTH-1:8] == '0) begin
              for (b = 0; b < STRB_WIDTH; b = b + 1) begin
                if (wstrb[b]) begin
                  memory[w_addr_q[7:2]][8*b+:8] <= wdata[8*b+:8];
                end
              end
            end else begin
              w_err_q <= 1'b1;
            end

            if (wlast || (w_cnt_q == w_len_q)) begin
              bid     <= w_id_q;
              bresp   <= (w_err_q || (w_addr_q[ADDR_WIDTH-1:8] != '0)) ? AXI_RESPONSE_DECODE_ERROR : AXI_RESPONSE_OKAY;
              bvalid  <= 1'b1;
              w_state <= STATE_WRITE_RESP;
            end else begin
              w_cnt_q <= w_cnt_q + 8'd1;
              if (w_burst_q == AXI_BURST_TYPE_INCR) begin
                w_addr_q <= w_addr_q + 32'd4;
              end
            end
          end
        end

        STATE_WRITE_RESP: begin
          if (bvalid && bready) begin
            bvalid  <= 1'b0;
            w_state <= STATE_WRITE_IDLE;
          end
        end

        default: w_state <= STATE_WRITE_IDLE;
      endcase
    end
  end

  // Advance read bursts only on completed handshakes.
  always @(posedge aclk or negedge aresetn) begin : p_read_channel
    if (!aresetn) begin
      r_state   <= STATE_READ_IDLE;
      r_id_q    <= '0;
      r_addr_q  <= '0;
      r_len_q   <= '0;
      r_cnt_q   <= '0;
      r_burst_q <= AXI_BURST_TYPE_INCR;
      rid       <= '0;
      rdata     <= '0;
      rresp     <= AXI_RESPONSE_OKAY;
      rlast     <= 1'b0;
      rvalid    <= 1'b0;
    end else begin
      case (r_state)
        STATE_READ_IDLE: begin
          rvalid <= 1'b0;
          rlast  <= 1'b0;
          if (arvalid && arready) begin
            r_id_q    <= arid;
            r_addr_q  <= araddr;
            r_len_q   <= arlen;
            r_cnt_q   <= 8'd0;
            r_burst_q <= arburst;
            rid       <= arid;
            if (araddr[ADDR_WIDTH-1:8] != '0) begin
              rdata <= '0;
              rresp <= AXI_RESPONSE_DECODE_ERROR;
            end else begin
              rdata <= memory[araddr[7:2]];
              rresp <= AXI_RESPONSE_OKAY;
            end
            rlast   <= (arlen == 8'd0);
            rvalid  <= 1'b1;
            r_state <= STATE_READ_DATA;
          end
        end

        STATE_READ_DATA: begin
          if (rvalid && rready) begin
            if (r_cnt_q == r_len_q) begin
              rvalid  <= 1'b0;
              rlast   <= 1'b0;
              r_state <= STATE_READ_IDLE;
            end else begin
              r_cnt_q  <= r_cnt_q + 8'd1;
              r_addr_q <= r_next_addr;
              rid      <= r_id_q;
              if (r_next_addr[ADDR_WIDTH-1:8] != '0) begin
                rdata <= '0;
                rresp <= AXI_RESPONSE_DECODE_ERROR;
              end else begin
                rdata <= memory[r_next_addr[7:2]];
                rresp <= AXI_RESPONSE_OKAY;
              end
              rlast  <= ((r_cnt_q + 8'd1) == r_len_q);
              rvalid <= 1'b1;
            end
          end
        end
      endcase
    end
  end

endmodule
