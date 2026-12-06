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
  logic [1:0]    wen;
endinterface

import peripheral_bb_pkg::*;

class peripheral_uvm_sequence_item extends uvm_sequence_item;
  // Global Signals
  bit               rst;  // Asynchronous reset active low

  rand bit [AW-1:0] addr;  // RAM address
  logic    [DW-1:0] dout;  // RAM data input
  rand bit [DW-1:0] din;   // RAM data output
  bit               cen;   // RAM chip enable (low active)
  bit      [   1:0] wen;   // RAM write enable (low active)

  // Constructor
  function new(string name = "peripheral_uvm_sequence_item");
    super.new(name);
  endfunction

  // Utility and Field declarations
  `uvm_object_utils_begin(peripheral_uvm_sequence_item)

  `uvm_field_int(rst, UVM_ALL_ON)  // Asynchronous reset active low

  `uvm_field_int(addr, UVM_ALL_ON)  // RAM address
  `uvm_field_int(dout, UVM_ALL_ON)  // RAM data input
  `uvm_field_int(din, UVM_ALL_ON)   // RAM data output
  `uvm_field_int(cen, UVM_ALL_ON)   // RAM chip enable (low active)
  `uvm_field_int(wen, UVM_ALL_ON)   // RAM write enable (low active)

  `uvm_object_utils_end

  // Constraints
  constraint addr_c {addr inside {[32'h00000000 : 32'hFFFFFFFF]};}
  constraint din_c {din inside {[32'h00000000 : 32'hFFFFFFFF]};}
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
  int next_address = 1;

  // Utility declaration
  `uvm_object_utils(peripheral_uvm_sequence)

  // Constructor
  function new(string name = "sequence");
    super.new(name);
  endfunction

  // Sequence body
  task body();
    req = peripheral_uvm_sequence_item::type_id::create("req");
    start_item(req);
    if (!req.randomize() with {addr == local::next_address;})
      `uvm_fatal("BB", "Cannot generate a fixture transaction")
    next_address++;
    finish_item(req);
  endtask
endclass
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
      @(posedge vif.mclk);
      seq_item_port.item_done();
    end
  endtask

  // Task: Single Write Transaction
  task write_phase_single;
    begin
      @(posedge vif.mclk);
      vif.addr <= req.addr;
      vif.din  <= req.din;
      vif.cen  <= 0;
      vif.wen  <= 0;

      @(posedge vif.mclk);
      vif.cen  <= 1;
    end
  endtask

  // Task: Single Read Transaction
  task read_phase_single;
    begin
      @(posedge vif.mclk);
      vif.addr <= req.addr;
      vif.din  <= req.din;
      vif.cen  <= 0;
      vif.wen  <= 2'b11;

      @(posedge vif.mclk);
      vif.cen  <= 1;
    end
  endtask
endclass
class peripheral_uvm_monitor extends uvm_monitor;
  `uvm_component_utils(peripheral_uvm_monitor)
  virtual peripheral_design_if vif;
  uvm_analysis_port #(peripheral_uvm_sequence_item) item_collect_port;

  function new(string name = "monitor", uvm_component parent = null);
    super.new(name, parent);
    item_collect_port = new("item_collect_port", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual peripheral_design_if)::get(this, "", "vif", vif))
      `uvm_fatal("BB", "Monitor interface is missing")
  endfunction

  task run_phase(uvm_phase phase);
    peripheral_uvm_sequence_item item;

    forever begin
      @(posedge vif.mclk);
      if (vif.rst && !vif.cen) begin
        item = peripheral_uvm_sequence_item::type_id::create("observed_access");
        item.addr = vif.addr;
        item.wen = vif.wen;
        item.din = vif.din;
        if (item.wen == 2'b11) begin
          @(negedge vif.mclk);
          item.dout = vif.dout;
        end
        item_collect_port.write(item);
      end
    end
  endtask
endclass

class peripheral_uvm_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(peripheral_uvm_scoreboard)
  uvm_analysis_imp #(peripheral_uvm_sequence_item, peripheral_uvm_scoreboard) item_collect_export;
  logic [DW-1:0] contents[bit [AW-1:0]];
  int written, checked;

  function new(string name = "scoreboard", uvm_component parent = null);
    super.new(name, parent);
    item_collect_export = new("item_collect_export", this);
  endfunction

  function void write(peripheral_uvm_sequence_item item);
    case (item.wen)
      2'b00: begin
        contents[item.addr] = item.din;
        written++;
      end
      2'b11: begin
        if (!contents.exists(item.addr) || item.dout !== contents[item.addr])
          `uvm_error("BB", $sformatf("Incorrect read at %h: got %h, expected %h", item.addr, item.dout, contents[item.addr]))
        checked++;
      end
      default: `uvm_error("BB", "Unexpected partial write in the fixture")
    endcase
  endfunction

  function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    if (checked != 5 || written != checked)
      `uvm_error("BB", $sformatf("Expected five write/read pairs, got %0d/%0d", written, checked))
  endfunction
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
      repeat (10) @(posedge vif.mclk);

      base_sequence.start(environment.agent.sequencer);
    end

    phase.drop_objection(this);
    `uvm_info(get_type_name, "End of TestCase", UVM_LOW);
  endtask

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
endclass
