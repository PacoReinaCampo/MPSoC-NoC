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
//              Peripheral-NTM for MPSoC                                      //
//              Neural Turing Machine for MPSoC                               //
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

package peripheral_noc_generator_pkg;
  import peripheral_noc_transaction_pkg::*;

  localparam int PACKETS = 9;

  function automatic peripheral_noc_transaction packet(int packet_id);
    case (packet_id)
      1: packet = {32'd0, 32'd0, 32'd3, 32'd0, 32'd8, 32'd24, 32'd1};
      2: packet = {32'd0, 32'd3, 32'd0, 32'd1, 32'd8, 32'd20, 32'd2};
      3: packet = {32'd0, 32'd1, 32'd2, 32'd0, 32'd1, 32'd0, 32'd3};
      4: packet = {32'd1, 32'd0, 32'd3, 32'd0, 32'd8, 32'd24, 32'd4};
      5: packet = {32'd1, 32'd3, 32'd0, 32'd1, 32'd3, 32'd12, 32'd5};
      6: packet = {32'd2, 32'd0, 32'd2, 32'd0, 32'd3, 32'd12, 32'd6};
      7: packet = {32'd2, 32'd3, 32'd2, 32'd1, 32'd3, 32'd0, 32'd7};
      8: packet = {32'd3, 32'd0, 32'd8, 32'd0, 32'd8, 32'd24, 32'd8};
      9: packet = {32'd3, 32'd8, 32'd0, 32'd1, 32'd3, 32'd12, 32'd9};

      default: $fatal(1, "Unknown NoC packet %0d", packet_id);
    endcase
  endfunction
endpackage
