`include "uvm_macros.svh"

// Share datapath test components across the test environment.
package peripheral_noc_uvm_vector_pkg;
  import uvm_pkg::*;
  import peripheral_noc_vector_data_pkg::*;

  `uvm_analysis_imp_decl(_expected)
  `uvm_analysis_imp_decl(_observed)

  // Carry transaction data between the sequencer and driver.
  class peripheral_vector_item extends uvm_sequence_item;
    `uvm_object_utils(peripheral_vector_item)
    // Vector to drive and the sampled result.
    noc_vector_t vector_data;
    noc_vector_sample_t sampled_data;

    // Initialize the UVM object identity.
    function new(input string name = "peripheral_vector_item"  /* UVM instance name. */);
      super.new(name);
    endfunction
  endclass

  // Build the test stimulus in issue order.
  class peripheral_vector_sequence extends uvm_sequence #(peripheral_vector_item);
    `uvm_object_utils(peripheral_vector_sequence)
    // Number of hardware units in this suite.
    int num_units;
    int count;

    // Initialize the UVM object identity.
    function new(input string name = "peripheral_vector_sequence"  /* UVM instance name. */);
      super.new(name);
    endfunction

    // Submit requests to the sequencer in test order.
    task body();
      // Vector file descriptor and row count.
      int                    file_id;
      peripheral_vector_item item;
      noc_vector_t           row;

      open_vectors(file_id, count);
      for (int index = 1; index <= count; index++) begin
        read_vector(file_id, index, num_units, row);
        item = peripheral_vector_item::type_id::create("item");
        start_item(item);
        item.vector_data = row;
        finish_item(item);
      end
      close_vectors(file_id, count);
    endtask
  endclass

  // Arbitrate requests for the driver.
  class peripheral_vector_sequencer extends uvm_sequencer #(peripheral_vector_item);
    `uvm_component_utils(peripheral_vector_sequencer)

    // Initialize the UVM object identity.
    function new(input string name,  // UVM instance name.
                 input uvm_component parent);  // Enclosing UVM component.
      super.new(name, parent);
    endfunction
  endclass

  // Drive transactions on the test interface.
  class peripheral_vector_driver extends uvm_driver #(peripheral_vector_item);
    `uvm_component_utils(peripheral_vector_driver)
    // Interface handle for transaction-level access.
    virtual peripheral_noc_vector_interface vif;
    uvm_analysis_port #(peripheral_vector_item) expected;

    // Initialize the UVM object identity.
    function new(input string name,  // UVM instance name.
                 input uvm_component parent);  // Enclosing UVM component.
      super.new(name, parent);
      expected = new("expected", this);
    endfunction

    // Set up component resources before the connection phase.
    function void build_phase(input uvm_phase phase  /* Build phase context. */);
      super.build_phase(phase);
      if (!uvm_config_db#(virtual peripheral_noc_vector_interface)::get(this, "", "vif", vif))
        `uvm_fatal("NOC", "Vector driver interface is missing")
    endfunction

    // Consume requests and drive the transfer signals.
    task run_phase(input uvm_phase phase);  // Run phase context.
      // Sequence item for the current transfer.
      peripheral_vector_item item;
      forever begin
        seq_item_port.get_next_item(item);
        expected.write(item);
        vif.present(item.vector_data);
        vif.sample = 1;
        #1ps;
        vif.sample = 0;
        vif.next_cycle();
        seq_item_port.item_done();
      end
    endtask
  endclass

  // Capture accepted transfers for checking.
  class peripheral_vector_monitor extends uvm_monitor;
    `uvm_component_utils(peripheral_vector_monitor)
    // Interface handle for transaction-level access.
    virtual peripheral_noc_vector_interface vif;
    uvm_analysis_port #(peripheral_vector_item) observed;

    // Initialize the UVM object identity.
    function new(input string name,  // UVM instance name.
                 input uvm_component parent);  // Enclosing UVM component.
      super.new(name, parent);
      observed = new("observed", this);
    endfunction

    // Set up component resources before the connection phase.
    function void build_phase(input uvm_phase phase);  // Build phase context.
      super.build_phase(phase);
      if (!uvm_config_db#(virtual peripheral_noc_vector_interface)::get(this, "", "vif", vif))
        `uvm_fatal("NOC", "Vector monitor interface is missing")
    endfunction

    // Sample transactions and forward them for comparison.
    task run_phase(input uvm_phase phase);  // Run phase context.
      // Sequence item for the current transfer.
      peripheral_vector_item item;
      forever begin
        @(posedge vif.sample);
        item              = peripheral_vector_item::type_id::create("observed_item");
        item.sampled_data = vif.snapshot();
        observed.write(item);
      end
    endtask
  endclass

  // Check completed transactions against expected values.
  class peripheral_vector_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(peripheral_vector_scoreboard)
    // Analysis endpoint for expected transfers.
    uvm_analysis_imp_expected #(peripheral_vector_item, peripheral_vector_scoreboard) expected;
    uvm_analysis_imp_observed #(peripheral_vector_item, peripheral_vector_scoreboard) observed;
    noc_vector_t pending;
    bit awaiting_sample;
    bit [7:0] compared;
    int checked;
    int num_units;
    int planned;

    // Initialize the UVM object identity.
    function new(input string name,  // UVM instance name.
                 input uvm_component parent);  // Enclosing UVM component.
      super.new(name, parent);
      expected = new("expected", this);
      observed = new("observed", this);
    endfunction

    // Record the issued vector for response matching.
    function void write_expected(input peripheral_vector_item item);  // Expected transaction.
      if (awaiting_sample) `uvm_fatal("NOC", "Previous vector was not observed")
      pending         = item.vector_data;
      awaiting_sample = 1;
    endfunction

    // Compare the sampled vector against the pending request.
    function void write_observed(input peripheral_vector_item item);  // Sampled transaction.
      // Sampled response for masked comparison.
      noc_vector_sample_t actual;

      actual = item.sampled_data;
      if (!awaiting_sample || pending.index != actual.index || pending.unit_id != actual.unit_id ||
          pending.reset != actual.reset || pending.stimulus !== actual.stimulus)
        `uvm_fatal("NOC", "Unexpected vector on the DUT interface")
      if ((actual.response & pending.mask) !== (pending.expected & pending.mask))
        `uvm_fatal("NOC", $sformatf(
                   "Vector %0d unit %0d saw %h, expected %h, mask %h",
                   pending.index,
                   pending.unit_id,
                   actual.response,
                   pending.expected,
                   pending.mask
                   ))
      if (pending.mask != '0) compared[pending.unit_id] = 1;
      checked++;
      awaiting_sample = 0;
    endfunction

    // Check the accumulated results after stimulus completes.
    function void check_phase(input uvm_phase phase  /* Check phase context. */);
      super.check_phase(phase);
      if (awaiting_sample || planned == 0 || checked != planned)
        `uvm_fatal("NOC", $sformatf("Expected %0d vectors, got %0d", planned, checked))
      for (int unit_id = 0; unit_id < num_units; unit_id++)
      if (!compared[unit_id]) `uvm_fatal("NOC", $sformatf("No comparison for unit %0d", unit_id))
    endfunction
  endclass

  // Coordinate the driver and monitor.
  class peripheral_vector_agent extends uvm_agent;
    `uvm_component_utils(peripheral_vector_agent)
    // Sequence arbitration and transfer components.
    peripheral_vector_sequencer sequencer;
    peripheral_vector_driver driver;
    peripheral_vector_monitor monitor;

    // Initialize the UVM object identity.
    function new(input string name,  // UVM instance name.
                 input uvm_component parent);  // Enclosing UVM component.
      super.new(name, parent);
    endfunction

    // Set up component resources before the connection phase.
    function void build_phase(input uvm_phase phase  /* Build phase context. */);
      super.build_phase(phase);
      sequencer = peripheral_vector_sequencer::type_id::create("sequencer", this);
      driver    = peripheral_vector_driver::type_id::create("driver", this);
      monitor   = peripheral_vector_monitor::type_id::create("monitor", this);
    endfunction

    // Connect transaction ports after component construction.
    function void connect_phase(input uvm_phase phase  /* Connection phase context. */);
      super.connect_phase(phase);
      driver.seq_item_port.connect(sequencer.seq_item_export);
    endfunction
  endclass

  // Connect stimulus and checking components.
  class peripheral_vector_environment extends uvm_env;
    `uvm_component_utils(peripheral_vector_environment)
    // Agent and checking resources.
    peripheral_vector_agent agent;
    peripheral_vector_scoreboard scoreboard;

    // Initialize the UVM object identity.
    function new(input string name,  // UVM instance name.
                 input uvm_component parent);  // Enclosing UVM component.
      super.new(name, parent);
    endfunction

    // Set up component resources before the connection phase.
    function void build_phase(input uvm_phase phase  /* Build phase context. */);
      super.build_phase(phase);
      agent      = peripheral_vector_agent::type_id::create("agent", this);
      scoreboard = peripheral_vector_scoreboard::type_id::create("scoreboard", this);
    endfunction

    // Connect transaction ports after component construction.
    function void connect_phase(input uvm_phase phase  /* Connection phase context. */);
      super.connect_phase(phase);
      agent.driver.expected.connect(scoreboard.expected);
      agent.monitor.observed.connect(scoreboard.observed);
    endfunction
  endclass

  // Coordinate the stimulus and completion checks.
  virtual class peripheral_vector_test extends uvm_test;
    // Container for stimulus and checking components.
    peripheral_vector_environment environment;
    // Require each suite to specify its own unit count.
    pure virtual function int unit_count();

    // Initialize the UVM object identity.
    function new(input string name,  // UVM instance name.
                 input uvm_component parent);  // Enclosing UVM component.
      super.new(name, parent);
    endfunction

    // Set up component resources before the connection phase.
    function void build_phase(input uvm_phase phase  /* Build phase context. */);
      super.build_phase(phase);
      environment = peripheral_vector_environment::type_id::create("environment", this);
    endfunction

    // Launch the verification scenario.
    task run_phase(input uvm_phase phase  /* Run phase context. */);
      // Stimulus issued through the active sequencer.
      peripheral_vector_sequence stimulus;
      phase.raise_objection(this);
      stimulus                         = peripheral_vector_sequence::type_id::create("stimulus");
      stimulus.num_units               = unit_count();
      environment.scoreboard.num_units = stimulus.num_units;
      stimulus.start(environment.agent.sequencer);
      environment.scoreboard.planned = stimulus.count;
      phase.drop_objection(this);
    endtask

    // Report the final verification outcome.
    function void report_phase(input uvm_phase phase  /* Report phase context. */);
      super.report_phase(phase);
      $display("NoC vectors PASS (%0d)", environment.scoreboard.checked);
      $display("NoC suite PASS");
    endfunction
  endclass

  // Coordinate the stimulus and completion checks.
  class peripheral_noc_main_test extends peripheral_vector_test;
    `uvm_component_utils(peripheral_noc_main_test)

    // Initialize the UVM object identity.
    function new(input string name,  // UVM instance name.
                 input uvm_component parent);  // Enclosing UVM component.
      super.new(name, parent);
    endfunction

    // Return the number of units exercised by this suite.
    function int unit_count();
      return 6;
    endfunction
  endclass
endpackage
