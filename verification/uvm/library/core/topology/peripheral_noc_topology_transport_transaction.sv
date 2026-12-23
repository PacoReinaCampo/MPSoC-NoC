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

// Share packet descriptors and flit encoding across the test environment.
package peripheral_noc_transaction_pkg;
  // Describe a routed packet and its stall scenario.
  typedef struct packed {
    // Fabric, endpoint and traffic parameters.
    int network;
    int source;
    int destination;
    int channel;
    int length;
    int stall;
    int packet_id;
  } peripheral_noc_transaction_t;

  // Capture handshakes and output data on one cycle.
  typedef struct packed {
    // Handshake results and selected output data.
    logic input_handshake;
    logic unexpected_valid;
    logic output_handshake;
    logic output_last;
    logic [31:0] output_data;
  } peripheral_noc_sample_t;

  // Encode the destination in the header and tag later flits by packet and index.
  function automatic logic [31:0] flit(input int index,  // Position in the sequence.
                                       input int destination,  // Destination node.
                                       input int packet_id);  // Packet identifier.
    return index == 0 ? (destination << 27) | packet_id : 32'h5a000000 | (packet_id << 8) | index;
  endfunction
endpackage
