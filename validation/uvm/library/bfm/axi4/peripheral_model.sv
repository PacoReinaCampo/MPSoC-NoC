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
endinterface

class peripheral_uvm_sequence_item extends uvm_sequence_item;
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

  // Constructor
  function new(string name = "peripheral_uvm_sequence_item");
    super.new(name);
  endfunction

  // Utility and Field declarations
  `uvm_object_utils_begin(peripheral_uvm_sequence_item)

  // Global Signals
  `uvm_field_int(aresetn, UVM_ALL_ON)  // Active LOW

  // Write Address Channel
  `uvm_field_int(awid, UVM_ALL_ON)     // Address Write ID
  `uvm_field_int(awadr, UVM_ALL_ON)    // Write Address
  `uvm_field_int(awlen, UVM_ALL_ON)    // Burst Length
  `uvm_field_int(awsize, UVM_ALL_ON)   // Burst Size
  `uvm_field_int(awburst, UVM_ALL_ON)  // Burst Type
  `uvm_field_int(awlock, UVM_ALL_ON)   // Lock Type
  `uvm_field_int(awcache, UVM_ALL_ON)  // Cache Type
  `uvm_field_int(awprot, UVM_ALL_ON)   // Protection Type
  `uvm_field_int(awvalid, UVM_ALL_ON)  // Write Address Valid

  // Write Data Channel
  `uvm_field_int(wid, UVM_ALL_ON)     // Write ID
  `uvm_field_int(wrdata, UVM_ALL_ON)  // Write Data
  `uvm_field_int(wstrb, UVM_ALL_ON)   // Write Strobes
  `uvm_field_int(wlast, UVM_ALL_ON)   // Write Last
  `uvm_field_int(wvalid, UVM_ALL_ON)  // Write Valid

  // Write Response CHannel
  `uvm_field_int(bid, UVM_ALL_ON)     // Response ID
  `uvm_field_int(bresp, UVM_ALL_ON)   // Write Response
  `uvm_field_int(bvalid, UVM_ALL_ON)  // Write Response Valid

  // Read Address Channel
  `uvm_field_int(arid, UVM_ALL_ON)     // Read Address ID
  `uvm_field_int(araddr, UVM_ALL_ON)   // Read Address
  `uvm_field_int(arlen, UVM_ALL_ON)    // Burst Length
  `uvm_field_int(arsize, UVM_ALL_ON)   // Burst Size
  `uvm_field_int(arlock, UVM_ALL_ON)   // Lock Type
  `uvm_field_int(arcache, UVM_ALL_ON)  // Cache Type
  `uvm_field_int(arprot, UVM_ALL_ON)   // Protection Type
  `uvm_field_int(arvalid, UVM_ALL_ON)  // Read Address Valid

  // Read Data Channel
  `uvm_field_int(rready, UVM_ALL_ON)  // Read Ready

  `uvm_object_utils_end

  // Constraints
  constraint awadr_c {awadr inside {[32'h00000000 : 32'hFFFFFFFF]};}
  constraint wrdata_c {wrdata inside {[32'h00000000 : 32'hFFFFFFFF]};}
  constraint araddr_c {araddr inside {[32'h00000000 : 32'hFFFFFFFF]};}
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
      vif.wrdata  <= req.wrdata;
      vif.wstrb   <= 4'hF;
      vif.wlast   <= 1;
      @(posedge vif.wready);

      // Response Phase
      vif.wid    <= 0;
      vif.wvalid <= 0;
      vif.wrdata <= 'bX;
      vif.wstrb  <= 0;
      vif.wlast  <= 0;
    end
  endtask

  // Task: Single Read Transaction
  task read_phase_single;
    begin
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
      // Operate in a synchronous manner
      @(posedge vif.aclk);

      // Address Phase
      monitor_item.awid    <= vif.awid;
      monitor_item.awadr   <= vif.awadr;
      monitor_item.awvalid <= vif.awvalid;
      monitor_item.awlen   <= vif.awlen;
      monitor_item.awsize  <= vif.awsize;
      monitor_item.awburst <= vif.awburst;
      monitor_item.awlock  <= vif.awlock;
      monitor_item.awcache <= vif.awcache;
      monitor_item.awprot  <= vif.awprot;
      @(posedge vif.awready);

      // Data Phase
      monitor_item.awvalid <= vif.awvalid;
      monitor_item.awadr   <= vif.awadr;
      monitor_item.wid     <= vif.wid;
      monitor_item.wvalid  <= vif.wvalid;
      monitor_item.wrdata  <= vif.wrdata;
      monitor_item.wstrb   <= vif.wstrb;
      monitor_item.wlast   <= vif.wlast;
      @(posedge vif.wready);

      // Response Phase
      monitor_item.wid    <= vif.wid;
      monitor_item.wvalid <= vif.wvalid;
      monitor_item.wrdata <= vif.wrdata;
      monitor_item.wstrb  <= vif.wstrb;
      monitor_item.wlast  <= vif.wlast;
    end
  endtask

  // Task: Single Read Transaction
  task read_phase_single;
    begin
      // Address Phase
      monitor_item.arid    <= vif.arid;
      monitor_item.araddr  <= vif.awadr;
      monitor_item.arvalid <= vif.arvalid;
      monitor_item.arlen   <= vif.arlen;
      monitor_item.arsize  <= vif.arsize;
      monitor_item.arlock  <= vif.arlock;
      monitor_item.arcache <= vif.arcache;
      monitor_item.arprot  <= vif.arprot;
      monitor_item.rready  <= vif.rready;
      @(posedge vif.arready);

      // Data Phase
      monitor_item.arvalid <= vif.arvalid;
      monitor_item.rready  <= vif.rready;
      @(posedge vif.rvalid);

      monitor_item.rready <= vif.rready;
      monitor_item.rdata <= vif.rdata;
      @(negedge vif.rvalid);

      monitor_item.araddr <= vif.araddr;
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
        if (scoreboard_item.rdata !== scoreboard_item.wrdata) begin
          `uvm_error(get_name, $sformatf("Dis-Matched: Read = 0x%04x; Expected = 0x%04x", scoreboard_item.rdata, scoreboard_item.wrdata));
        end else begin
          `uvm_info(get_type_name, $sformatf("Matched: Read = 0x%04x; Expected = 0x%04x", scoreboard_item.rdata, scoreboard_item.wrdata), UVM_LOW);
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
      repeat (10) @(posedge vif.aclk);

      base_sequence.start(environment.agent.sequencer);
    end

    phase.drop_objection(this);
    `uvm_info(get_type_name, "End of TestCase", UVM_LOW);
  endtask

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
    vif.bid <= 0;     // Response ID
    vif.bresp <= 0;   // Write Response
    vif.bvalid <= 0;  // Write Response Valid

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
endclass
