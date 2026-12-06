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
endinterface

class peripheral_uvm_sequence_item extends uvm_sequence_item;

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

  // Constructor
  function new(string name = "peripheral_uvm_sequence_item");
    super.new(name);
  endfunction

  // Utility and Field declarations
  `uvm_object_utils_begin(peripheral_uvm_sequence_item)

  `uvm_field_int(presetn, UVM_ALL_ON)

  `uvm_field_int(paddr, UVM_ALL_ON)
  `uvm_field_int(pstrb, UVM_ALL_ON)
  `uvm_field_int(pwrite, UVM_ALL_ON)
  `uvm_field_int(pready, UVM_ALL_ON)
  `uvm_field_int(psel, UVM_ALL_ON)
  `uvm_field_int(pwdata, UVM_ALL_ON)
  `uvm_field_int(prdata, UVM_ALL_ON)
  `uvm_field_int(penable, UVM_ALL_ON)
  `uvm_field_int(pslverr, UVM_ALL_ON)

  `uvm_object_utils_end

  // Constraints
  constraint paddr_c {paddr inside {[32'h00000000 : 32'hFFFFFFFF]};}
  constraint pwdata_c {pwdata inside {[32'h00000000 : 32'hFFFFFFFF]};}
endclass
class peripheral_uvm_sequencer extends uvm_sequencer #(peripheral_uvm_sequence_item);
  // Utility declaration
  `uvm_component_utils(peripheral_uvm_sequencer)

  // Constructor
  function new(string name = "sequencer", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // Build phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
  endfunction
endclass
class peripheral_uvm_sequence extends uvm_sequence #(peripheral_uvm_sequence_item);
  // Sequence Item method instantiation
  peripheral_uvm_sequence_item req;

  // Utility declaration
  `uvm_object_utils(peripheral_uvm_sequence)

  // Constructor
  function new(string name = "sequence");
    super.new(name);
  endfunction

  // Sequence body
  task body();
    `uvm_info(get_type_name(), "Base Sequence: Inside Body", UVM_LOW);
    `uvm_do(req);
  endtask
endclass
import peripheral_apb4_pkg::*;

class peripheral_uvm_driver extends uvm_driver #(peripheral_uvm_sequence_item);
  // Virtual Interface
  virtual peripheral_design_if vif;

  // Utility declaration
  `uvm_component_utils(peripheral_uvm_driver)

  // Constructor
  function new(string name = "peripheral_uvm_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // Build phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual peripheral_design_if)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_type_name(), "Not set at top level");
    end
  endfunction

  // Run phase
  task run_phase(uvm_phase phase);
    forever begin
      // Driver to the DUT
      seq_item_port.get_next_item(req);

      // Single Write Transaction
      write_phase_single();

      // Single Read Transaction
      read_phase_single();

      seq_item_port.item_done();
    end
  endtask

  // Task: Single Write Transaction
  task write_phase_single;
    begin
      @(posedge vif.pclk);
      vif.paddr  = APB_ADDRESS_TEST;
      vif.pwrite = 1;
      vif.psel   = 1;
      vif.pwdata = req.pwdata;

      @(posedge vif.pclk);
      vif.psel    = 1;
      vif.penable = 1;

      @(posedge vif.pclk);
      vif.psel    = 0;
      vif.penable = 0;
    end
  endtask

  // Task: Single Read Transaction
  task read_phase_single;
    begin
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
class peripheral_uvm_monitor extends uvm_monitor;
  // Virtual Interface
  virtual peripheral_design_if vif;

  // UVM analysis port
  uvm_analysis_port #(peripheral_uvm_sequence_item) item_collect_port;

  // Sequence Item method instantiation
  peripheral_uvm_sequence_item monitor_item;

  // Utility declaration
  `uvm_component_utils(peripheral_uvm_monitor)

  // Constructor
  function new(string name = "monitor", uvm_component parent = null);
    super.new(name, parent);
    item_collect_port = new("item_collect_port", this);
    monitor_item      = new();
  endfunction

  // Build phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual peripheral_design_if)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_type_name(), "Not set at top level");
    end
  endfunction

  // Run phase
  task run_phase(uvm_phase phase);
    forever begin
      // Single Write Transaction
      write_phase_single();

      // Single Read Transaction
      read_phase_single();

      item_collect_port.write(monitor_item);
    end
  endtask

  // Task: Single Write Transaction
  task write_phase_single;
    begin
      @(posedge vif.pclk);
      monitor_item.paddr  = vif.paddr;
      monitor_item.pwrite = vif.pwrite;
      monitor_item.psel   = vif.psel;
      monitor_item.pwdata = vif.pwdata;

      @(posedge vif.pclk);
      monitor_item.psel    = vif.psel;
      monitor_item.penable = vif.penable;

      @(posedge vif.pclk);
      monitor_item.psel    = vif.psel;
      monitor_item.penable = vif.penable;

      monitor_item.prdata = vif.prdata;
    end
  endtask

  // Task: Single Read Transaction
  task read_phase_single;
    begin
      @(posedge vif.pclk);
      monitor_item.paddr   = vif.paddr;
      monitor_item.psel    = vif.psel;
      monitor_item.penable = vif.penable;

      @(posedge vif.pclk);
      monitor_item.psel    = vif.psel;
      monitor_item.penable = vif.penable;

      monitor_item.prdata = vif.prdata;
    end
  endtask
endclass
class peripheral_uvm_scoreboard extends uvm_scoreboard;
  uvm_analysis_imp #(peripheral_uvm_sequence_item, peripheral_uvm_scoreboard) item_collect_export;

  // Sequence Item method instantiation
  peripheral_uvm_sequence_item item_q [$];

  // Utility declaration
  `uvm_component_utils(peripheral_uvm_scoreboard)

  // Constructor
  function new(string name = "scoreboard", uvm_component parent = null);
    super.new(name, parent);
    item_collect_export = new("item_collect_export", this);
  endfunction

  // Build phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
  endfunction

  function void write(peripheral_uvm_sequence_item req);
    item_q.push_back(req);
  endfunction

  // Run phase
  task run_phase(uvm_phase phase);
    // Sequence Item method instantiation
    peripheral_uvm_sequence_item scoreboard_item;

    forever begin
      wait (item_q.size > 0);

      if (item_q.size > 0) begin
        scoreboard_item = item_q.pop_front();
        $display("----------------------------------------------------------------------------------------------------------");
        if (scoreboard_item.prdata !== scoreboard_item.pwdata) begin
          `uvm_error(get_name, $sformatf("Dis-Matched: Read = 0x%04x; Expected = 0x%04x", scoreboard_item.prdata, scoreboard_item.pwdata));
        end else begin
          `uvm_info(get_type_name, $sformatf("Matched: Read = 0x%04x; Expected = 0x%04x", scoreboard_item.prdata, scoreboard_item.pwdata), UVM_LOW);
        end
        $display("----------------------------------------------------------------------------------------------------------");
      end
    end
  endtask

endclass
class peripheral_uvm_agent extends uvm_agent;
  // Utility declaration
  `uvm_component_utils(peripheral_uvm_agent)

  // Driver method instantiation
  peripheral_uvm_driver    driver;

  // Sequencer method instantiation
  peripheral_uvm_sequencer sequencer;

  // Monitor method instantiation
  peripheral_uvm_monitor   monitor;

  // Constructor
  function new(string name = "peripheral_uvm_agent", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // Build phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    // Create driver and sequencer methods only for active agent
    if (get_is_active == UVM_ACTIVE) begin
      driver    = peripheral_uvm_driver::type_id::create("driver", this);
      sequencer = peripheral_uvm_sequencer::type_id::create("sequencer", this);
    end

    // Create monitor method
    monitor = peripheral_uvm_monitor::type_id::create("monitor", this);
  endfunction

  // Connect phase
  function void connect_phase(uvm_phase phase);
    // Connecting the driver and sequencer port
    if (get_is_active == UVM_ACTIVE) begin
      driver.seq_item_port.connect(sequencer.seq_item_export);
    end
  endfunction
endclass
class peripheral_uvm_environment extends uvm_env;
  // Utility declaration
  `uvm_component_utils(peripheral_uvm_environment)

  // Agent method instantiation
  peripheral_uvm_agent      agent;

  // ScoreBoard method instantiation
  peripheral_uvm_scoreboard scoreboard;

  // Constructor
  function new(string name = "environment", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // Build phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    // Create agent method
    agent      = peripheral_uvm_agent::type_id::create("agent", this);

    // Create scoreboard method
    scoreboard = peripheral_uvm_scoreboard::type_id::create("scoreboard", this);
  endfunction

  // Connect phase
  function void connect_phase(uvm_phase phase);
    // Connecting the driver and sequencer port
    agent.monitor.item_collect_port.connect(scoreboard.item_collect_export);
  endfunction
endclass

class peripheral_uvm_test extends uvm_test;
  // Virtual Interface
  virtual peripheral_design_if vif;

  // Environment method instantiation
  peripheral_uvm_environment environment;

  // Sequence method instantiation
  peripheral_uvm_sequence   base_sequence;

  // Utility declaration
  `uvm_component_utils(peripheral_uvm_test)

  // Constructor
  function new(string name = "base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // Build phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual peripheral_design_if)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_type_name(), "Not set at top level");
    end

    // Create environment method
    environment = peripheral_uvm_environment::type_id::create("environment", this);
  endfunction

  // Run phase
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);

    // Create sequence method
    base_sequence = peripheral_uvm_sequence::type_id::create("base_sequence");

    apply_reset();

    repeat (5) begin
      repeat (10) @(posedge vif.pclk);

      base_sequence.start(environment.agent.sequencer);
    end

    phase.drop_objection(this);
    `uvm_info(get_type_name, "End of TestCase", UVM_LOW);
  endtask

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
endclass
