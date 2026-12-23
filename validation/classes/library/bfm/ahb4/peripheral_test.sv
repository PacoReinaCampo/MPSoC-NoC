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
//              Classes BFM Test Module                                       //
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

// Reset the AHB-Lite interface and launch the class-based test.
module peripheral_test (
  // Access the AHB-Lite bus through the shared test interface.
  peripheral_design_if vif
);
  // Container for stimulus and checking components.
  peripheral_environment environment;

  // Start the bus test after simulation initialization.
  initial begin : p_run_test
    environment = new(vif);
    apply_reset();
    environment.agent.generator.count = 8;
    environment.run();
  end

  // Hold the bus idle during reset and release it before stimulus starts.
  task apply_reset();
    vif.hresetn   = 1'b0;
    vif.hsel      = 1'b0;
    vif.haddr     = 32'h0;
    vif.htrans    = HTRANS_IDLE;
    vif.hwrite    = 1'b0;
    vif.hsize     = HSIZE_WORD;
    vif.hburst    = HBURST_SINGLE;
    vif.hprot     = HPROT_DATA;
    vif.hmastlock = 1'b0;
    vif.hwdata    = 32'h0;
    vif.hready    = 1'b1;
    repeat (3) @(negedge vif.hclk);
    vif.hresetn = 1'b1;
    @(negedge vif.hclk);
  endtask
endmodule
