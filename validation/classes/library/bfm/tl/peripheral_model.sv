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

interface peripheral_design_if (
  input logic aclk
);

  // Global Signals
  logic        aresetn; // Active LOW

  // Write Address Channel
  logic [ 3:0] awid;     // Address Write ID
  logic [31:0] awadr;    // Write Address
  logic [ 3:0] awlen;    // Burst Length
  logic [ 2:0] awsize;   // Burst Size
  logic [ 1:0] awburst;  // Burst Type
  logic [ 1:0] awlock;   // Lock Type
  logic [ 3:0] awcache;  // Cache Type
  logic [ 2:0] awprot;   // Protection Type
  logic        awvalid;  // Write Address Valid
  logic        awready;  // Write Address Ready

  // Write Data Channel
  logic [ 3:0] wid;     // Write ID
  logic [31:0] wrdata;  // Write Data
  logic [ 3:0] wstrb;   // Write Strobes
  logic        wlast;   // Write Last
  logic        wvalid;  // Write Valid
  logic        wready;  // Write Ready

  // Write Response CHannel
  logic [3:0] bid;     // Response ID
  logic [1:0] bresp;   // Write Response
  logic       bvalid;  // Write Response Valid
  logic       bready;  // Response Ready

  // Read Address Channel
  logic [ 3:0] arid;     // Read Address ID
  logic [31:0] araddr;   // Read Address
  logic [ 3:0] arlen;    // Burst Length
  logic [ 2:0] arsize;   // Burst Size
  logic [ 1:0] arlock;   // Lock Type
  logic [ 3:0] arcache;  // Cache Type
  logic [ 2:0] arprot;   // Protection Type
  logic        arvalid;  // Read Address Valid
  logic        arready;  // Read Address Ready

  // Read Data Channel
  logic [ 3:0] rid;     // Read ID
  logic [31:0] rdata;   // Read Data
  logic [ 1:0] rresp;   // Read Response
  logic        rlast;   // Read Last
  logic        rvalid;  // Read Valid
  logic        rready;  // Read Ready

  // clocking driver_cb @(posedge CLK);
  //   default input #1 output #1;
  // endclocking

endinterface

class peripheral_transaction;
  // Global Signals
  bit             aresetn;  // Active LOW

  // Write Address Channel
  bit      [ 3:0] awid;     // Address Write ID
  rand bit [31:0] awadr;    // Write Address
  bit      [ 3:0] awlen;    // Burst Length
  bit      [ 2:0] awsize;   // Burst Size
  bit      [ 1:0] awburst;  // Burst Type
  bit      [ 1:0] awlock;   // Lock Type
  bit      [ 3:0] awcache;  // Cache Type
  bit      [ 2:0] awprot;   // Protection Type
  bit             awvalid;  // Write Address Valid
  bit             awready;  // Write Address Ready

  // Write Data Channel
  bit      [ 3:0] wid;     // Write ID
  rand bit [31:0] wrdata;  // Write Data
  bit      [ 3:0] wstrb;   // Write Strobes
  bit             wlast;   // Write Last
  bit             wvalid;  // Write Valid
  bit             wready;  // Write Ready

  // Write Response CHannel
  bit       [3:0] bid;     // Response ID
  bit       [1:0] bresp;   // Write Response
  bit             bvalid;  // Write Response Valid
  bit             bready;  // Response Ready

  // Read Address Channel
  bit      [ 3:0] arid;     // Read Address ID
  rand bit [31:0] araddr;   // Read Address
  bit      [ 3:0] arlen;    // Burst Length
  bit      [ 2:0] arsize;   // Burst Size
  bit      [ 1:0] arlock;   // Lock Type
  bit      [ 3:0] arcache;  // Cache Type
  bit      [ 2:0] arprot;   // Protection Type
  bit             arvalid;  // Read Address Valid
  bit             arready;  // Read Address Ready

  // Read Data Channel
  bit      [ 3:0] rid;     // Read ID
  bit      [31:0] rdata;   // Read Data
  bit      [ 1:0] rresp;   // Read Response
  bit             rlast;   // Read Last
  bit             rvalid;  // Read Valid
  bit             rready;  // Read Ready

  // Constraints
  constraint awadr_c {awadr inside {[32'h00000000 : 32'hFFFFFFFF]};}
  constraint wrdata_c {wrdata inside {[32'h00000000 : 32'hFFFFFFFF]};}
  constraint araddr_c {araddr inside {[32'h00000000 : 32'hFFFFFFFF]};}
endclass
class peripheral_generator;
  int count;

  mailbox generator_to_driver;

  // Transaction method instantiation
  peripheral_transaction transaction;

  // Constructor
  function new(mailbox generator_to_driver);
    this.generator_to_driver = generator_to_driver;
  endfunction

  task run;
    repeat (count) begin
      // Create transaction method
      transaction = new();

      void'(transaction.randomize());
      generator_to_driver.put(transaction);
    end
  endtask
endclass
import peripheral_axi4_pkg::*;

class peripheral_driver;
  // Interface instantiation
  virtual peripheral_design_if vif;

  mailbox generator_to_driver;

  // Transaction method instantiation
  peripheral_transaction transaction;

  // Constructor
  function new(mailbox generator_to_driver, virtual peripheral_design_if vif);
    this.generator_to_driver = generator_to_driver;

    this.vif = vif;
  endfunction

  task run;
    forever begin
      // Driver to the DUT      
      generator_to_driver.get(transaction);

      // Operate in a synchronous manner
      @(posedge vif.aclk);

      // Address Phase
      vif.awid    <= 0;
      vif.awadr   <= AXI_ADDRESS_TEST;
      vif.awvalid <= 1;
      vif.awlen   <= AXI_BURST_LENGTH_1;
      vif.awsize  <= AXI_BURST_SIZE_WORD;
      vif.awburst <= AXI_BURST_TYPE_FIXED;
      vif.awlock  <= AXI_LOCK_NORMAL;
      vif.awcache <= 0;
      vif.awprot  <= AXI_PROTECTION_NORMAL;
      @(posedge vif.awready);

      // Data Phase
      vif.awvalid <= 0;
      vif.awadr   <= 'bX;
      vif.wid     <= 0;
      vif.wvalid  <= 1;
      vif.wrdata  <= transaction.wrdata;
      vif.wstrb   <= 4'hF;
      vif.wlast   <= 1;
      @(posedge vif.wready);

      // Response Phase
      vif.wid    <= 0;
      vif.wvalid <= 0;
      vif.wrdata <= 'bX;
      vif.wstrb  <= 0;
      vif.wlast  <= 0;

      // Address Phase
      vif.arid    <= 0;
      vif.araddr  <= AXI_ADDRESS_TEST;
      vif.arvalid <= 1;
      vif.arlen   <= AXI_BURST_LENGTH_1;
      vif.arsize  <= AXI_BURST_SIZE_WORD;
      vif.arlock  <= AXI_LOCK_NORMAL;
      vif.arcache <= 0;
      vif.arprot  <= AXI_PROTECTION_NORMAL;
      vif.rready  <= 0;
      @(posedge vif.arready);

      // Data Phase
      vif.arvalid <= 0;
      vif.rready  <= 1;
      @(posedge vif.rvalid);

      vif.rready <= 0;
      @(negedge vif.rvalid);

      vif.araddr <= 'bx;
    end
  endtask
endclass
class peripheral_monitor;
  // Interface instantiation
  virtual peripheral_design_if vif;

  mailbox monitor_to_scoreboard;

  // Constructor
  function new(mailbox monitor_to_scoreboard, virtual peripheral_design_if vif);
    this.vif = vif;

    this.monitor_to_scoreboard = monitor_to_scoreboard;
  endfunction

  task run;
    forever begin
      // Transaction method instantiation
      peripheral_transaction monitor_transaction;

      // Create transaction method
      monitor_transaction = new();

      // Operate in a synchronous manner
      @(posedge vif.aclk);

      // Address Phase
      monitor_transaction.awid    = vif.awid;
      monitor_transaction.awadr   = vif.awadr;
      monitor_transaction.awvalid = vif.awvalid;
      monitor_transaction.awlen   = vif.awlen;
      monitor_transaction.awsize  = vif.awsize;
      monitor_transaction.awburst = vif.awburst;
      monitor_transaction.awlock  = vif.awlock;
      monitor_transaction.awcache = vif.awcache;
      monitor_transaction.awprot  = vif.awprot;
      @(posedge vif.awready);

      // Data Phase
      monitor_transaction.awvalid = vif.awvalid;
      monitor_transaction.awadr   = vif.awadr;
      monitor_transaction.wid     = vif.wid;
      monitor_transaction.wvalid  = vif.wvalid;
      monitor_transaction.wrdata  = vif.wrdata;
      monitor_transaction.wstrb   = vif.wstrb;
      monitor_transaction.wlast   = vif.wlast;
      @(posedge vif.wready);

      // Response Phase
      monitor_transaction.wid    = vif.wid;
      monitor_transaction.wvalid = vif.wvalid;
      monitor_transaction.wrdata = vif.wrdata;
      monitor_transaction.wstrb  = vif.wstrb;
      monitor_transaction.wlast  = vif.wlast;

      // Address Phase
      monitor_transaction.arid    = vif.arid;
      monitor_transaction.araddr  = vif.awadr;
      monitor_transaction.arvalid = vif.arvalid;
      monitor_transaction.arlen   = vif.arlen;
      monitor_transaction.arsize  = vif.arsize;
      monitor_transaction.arlock  = vif.arlock;
      monitor_transaction.arcache = vif.arcache;
      monitor_transaction.arprot  = vif.arprot;
      monitor_transaction.rready  = vif.rready;
      @(posedge vif.arready);

      // Data Phase
      monitor_transaction.arvalid = vif.arvalid;
      monitor_transaction.rready  = vif.rready;
      @(posedge vif.rvalid);

      monitor_transaction.rready = vif.rready;
      monitor_transaction.rdata  = vif.rdata;
      @(negedge vif.rvalid);

      monitor_transaction.araddr = vif.araddr;

      monitor_to_scoreboard.put(monitor_transaction);
    end
  endtask
endclass
class peripheral_scoreboard;
  int compare_cnt;

  mailbox monitor_to_scoreboard;

  // Constructor
  function new(mailbox monitor_to_scoreboard);
    this.monitor_to_scoreboard = monitor_to_scoreboard;
  endfunction

  task run;
    forever begin
      // Transaction method instantiation
      peripheral_transaction transaction;

      // Create transaction method
      transaction = new();

      monitor_to_scoreboard.get(transaction);

      if (transaction.rdata !== transaction.wrdata) begin
        $display("Dis-Matched: Read = 0x%04x; Expected = 0x%04x", transaction.rdata, transaction.wrdata);
      end else begin
        $display("Matched: Read = 0x%04x; Expected = 0x%04x", transaction.rdata, transaction.wrdata);
      end
      compare_cnt++;
    end
  endtask
endclass
class peripheral_agent;
  // Driver method instantiation
  peripheral_driver    driver;

  // Monitor method instantiation
  peripheral_monitor   monitor;

  // Generator method instantiation
  peripheral_generator generator;

  mailbox generator_to_driver;

  // Virtual Interface
  virtual peripheral_design_if vif;

  // Constructor
  function new(virtual peripheral_design_if vif, mailbox monitor_to_scoreboard);
    generator_to_driver = new();

    // Create driver method
    driver = new(generator_to_driver, vif);

    // Create monitor method
    monitor = new(monitor_to_scoreboard, vif);

    // Create generator method
    generator = new(generator_to_driver);
  endfunction

  task run();
    fork
      driver.run();
      monitor.run();
      generator.run();
    join_any
  endtask

endclass
class peripheral_environment;
  // Agent method instantiation
  peripheral_agent      agent;

  // ScoreBoard method instantiation
  peripheral_scoreboard scoreboard;

  mailbox monitor_to_scoreboard;

  // Constructor
  function new(virtual peripheral_design_if vif);
    monitor_to_scoreboard = new();

    // Create agent method
    agent                 = new(vif, monitor_to_scoreboard);

    // Create scoreboard method
    scoreboard            = new(monitor_to_scoreboard);
  endfunction

  task run();
    fork
      agent.run();
      scoreboard.run();
    join_any

    wait (agent.generator.count == scoreboard.compare_cnt);
    $finish;
  endtask
endclass

program peripheral_test (
  // Interface instantiation
  peripheral_design_if vif
);

  // Environment method instantiation
  peripheral_environment environment;

  initial begin
    // Create environment method
    environment = new(vif);

    apply_reset();

    environment.agent.generator.count = 5;

    environment.run();
  end

  task apply_reset();
    // Global Signals
    vif.aresetn <= 0;  // Active LOW

    // Write Address Channel
    vif.awid <= 0;     // Address Write ID
    vif.awadr <= 0;    // Write Address
    vif.awlen <= 0;    // Burst Length
    vif.awsize <= 0;   // Burst Size
    vif.awburst <= 0;  // Burst Type
    vif.awlock <= 0;   // Lock Type
    vif.awcache <= 0;  // Cache Type
    vif.awprot <= 0;   // Protection Type
    vif.awvalid <= 0;  // Write Address Valid

    // Write Data Channel
    vif.wid <= 0;     // Write ID
    vif.wrdata <= 0;  // Write Data
    vif.wstrb <= 0;   // Write Strobes
    vif.wlast <= 0;   // Write Last
    vif.wvalid <= 0;  // Write Valid

    // Write Response CHannel
    vif.bready <= 0;  // Response Ready

    // Read Address Channel
    vif.arid <= 0;     // Read Address ID
    vif.araddr <= 0;   // Read Address
    vif.arlen <= 0;    // Burst Length
    vif.arsize <= 0;   // Burst Size
    vif.arlock <= 0;   // Lock Type
    vif.arcache <= 0;  // Cache Type
    vif.arprot <= 0;   // Protection Type
    vif.arvalid <= 0;  // Read Address Valid

    // Read Data Channel
    vif.rready <= 0;  // Read Ready

    repeat (5) @(posedge vif.aclk);

    vif.aresetn <= 1;  // Inactive HIGH
  endtask
endprogram
