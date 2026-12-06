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

import peripheral_bb_pkg::*;

interface peripheral_design_if (
  input logic mclk
);

  logic          rst;  // RAM reset

  logic [AW-1:0] addr;  // RAM address
  logic [DW-1:0] dout;  // RAM data output
  logic [DW-1:0] din;   // RAM data input
  logic          cen;   // RAM chip enable (low active)
  logic [   1:0] wen;   // RAM write enable (low active)

  // clocking driver_cb @(posedge CLK);
  //   default input #1 output #1;
  // endclocking

endinterface

import peripheral_bb_pkg::*;

class peripheral_transaction;
  // Global Signals
  bit               rst;  // Asynchronous reset active low

  rand bit [AW-1:0] addr;  // RAM address
  bit      [DW-1:0] dout;  // RAM data input
  rand bit [DW-1:0] din;   // RAM data output
  bit               cen;   // RAM chip enable (low active)
  bit      [   1:0] wen;   // RAM write enable (low active)

  // Constraints
  constraint addr_c {addr inside {[32'h00000000 : 32'hFFFFFFFF]};}
  constraint din_c {din inside {[32'h00000000 : 32'hFFFFFFFF]};}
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
import peripheral_bb_pkg::*;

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

      @(posedge vif.mclk);
      vif.addr <= 15;
      vif.din  <= transaction.din;
      vif.cen  <= 0;
      vif.wen  <= 0;

      @(posedge vif.mclk);
      vif.cen  <= 1;

      @(posedge vif.mclk);
      vif.addr <= 15;
      vif.din  <= transaction.din;
      vif.cen  <= 0;
      vif.wen  <= 1;

      @(posedge vif.mclk);
      vif.cen  <= 1;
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

      @(posedge vif.mclk);

      monitor_transaction.addr = vif.addr;
      monitor_transaction.din  = vif.din;
      monitor_transaction.dout = vif.dout;
      monitor_transaction.cen  = vif.cen;
      monitor_transaction.wen  = vif.wen;

      @(posedge vif.mclk);
      monitor_transaction.cen  = vif.cen;

      @(posedge vif.mclk);
      monitor_transaction.addr = vif.addr;
      monitor_transaction.din  = vif.din;
      monitor_transaction.dout = vif.dout;
      monitor_transaction.cen  = vif.cen;
      monitor_transaction.wen  = vif.wen;

      @(posedge vif.mclk);
      monitor_transaction.cen  = vif.cen;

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

      if (transaction.dout !== transaction.din) begin
        $display("Dis-Matched: Read = 0x%04x; Expected = 0x%04x", transaction.dout, transaction.din);
      end else begin
        $display("Matched: Read = 0x%04x; Expected = 0x%04x", transaction.dout, transaction.din);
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
    vif.rst <= 0;  // Active LOW

    vif.addr <= 0;
    vif.din  <= 0;
    vif.cen  <= 1;
    vif.wen  <= 0;

    repeat (5) @(posedge vif.mclk);

    vif.rst <= 1;  // Inactive HIGH
  endtask
endprogram
