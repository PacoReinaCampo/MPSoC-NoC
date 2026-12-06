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

import peripheral_apb4_pkg::*;

interface peripheral_design_if (
  input logic pclk
);

  logic                  presetn;

  logic [PADDR_SIZE-1:0] paddr;
  logic [           1:0] pstrb;
  logic                  pwrite;
  logic                  pready;
  logic                  psel;
  logic [PDATA_SIZE-1:0] pwdata;
  logic [PDATA_SIZE-1:0] prdata;
  logic                  penable;
  logic                  pslverr;

  // clocking driver_cb @(posedge CLK);
  //   default input #1 output #1;
  // endclocking

endinterface

import peripheral_apb4_pkg::*;

class peripheral_transaction;
  bit                       presetn;

  rand bit [PADDR_SIZE-1:0] paddr;
  bit      [           1:0] pstrb;
  bit                       pwrite;
  bit                       pready;
  bit                       psel;
  rand bit [PDATA_SIZE-1:0] pwdata;
  bit      [PDATA_SIZE-1:0] prdata;
  bit                       penable;
  bit                       pslverr;

  // Constraints
  constraint paddr_c {paddr inside {[32'h00000000 : 32'hFFFFFFFF]};}
  constraint pwdata_c {pwdata inside {[32'h00000000 : 32'hFFFFFFFF]};}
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
import peripheral_apb4_pkg::*;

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

      // Task: Write
      @(posedge vif.pclk);
      vif.paddr  = APB_ADDRESS_TEST;
      vif.pwrite = 1;
      vif.psel   = 1;
      vif.pwdata = transaction.pwdata;

      @(posedge vif.pclk);
      vif.psel    = 1;
      vif.penable = 1;

      @(posedge vif.pclk);
      vif.psel    = 0;
      vif.penable = 0;

      // Task: Read
      @(posedge vif.pclk);
      vif.pwrite  = 0;
      vif.psel    = 1;
      vif.penable = 0;

      @(posedge vif.pclk);
      vif.paddr   = APB_ADDRESS_TEST;
      vif.psel    = 1;
      vif.penable = 1;

      @(posedge vif.pclk);
      vif.psel    = 0;
      vif.penable = 0;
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

      // Task: Write
      @(posedge vif.pclk);
      monitor_transaction.paddr  = vif.paddr;
      monitor_transaction.pwrite = vif.pwrite;
      monitor_transaction.psel   = vif.psel;
      monitor_transaction.pwdata = vif.pwdata;

      @(posedge vif.pclk);
      monitor_transaction.psel    = vif.psel;
      monitor_transaction.penable = vif.penable;

      @(posedge vif.pclk);
      monitor_transaction.psel    = vif.psel;
      monitor_transaction.penable = vif.penable;

      monitor_transaction.prdata = vif.prdata;

      // Task: Read
      @(posedge vif.pclk);
      monitor_transaction.pwrite  = vif.pwrite;
      monitor_transaction.psel    = vif.psel;
      monitor_transaction.penable = vif.penable;

      @(posedge vif.pclk);
      monitor_transaction.paddr   = vif.paddr;
      monitor_transaction.psel    = vif.psel;
      monitor_transaction.penable = vif.penable;

      @(posedge vif.pclk);
      monitor_transaction.psel    = vif.psel;
      monitor_transaction.penable = vif.penable;

      monitor_transaction.prdata = vif.prdata;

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

      if (transaction.prdata !== transaction.pwdata) begin
        $display("Dis-Matched: Read = 0x%04x; Expected = 0x%04x", transaction.prdata, transaction.pwdata);
      end else begin
        $display("Matched: Read = 0x%04x; Expected = 0x%04x", transaction.prdata, transaction.pwdata);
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
    vif.presetn <= 1;  // Active HIGH

    vif.paddr   = 0;
    vif.pstrb   = 0;
    vif.pwrite  = 0;
    vif.psel    = 0;
    vif.pwdata  = 0;
    vif.penable = 0;

    repeat (5) @(posedge vif.pclk);

    vif.presetn <= 0;  // Inactive LOW
  endtask
endprogram
