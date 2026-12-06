`include "uvm_macros.svh"

package peripheral_noc_uvm_vector_pkg;
  import uvm_pkg::*;
  import peripheral_noc_vector_data_pkg::*;

  `uvm_analysis_imp_decl(_expected)
  `uvm_analysis_imp_decl(_observed)

  class peripheral_vector_item extends uvm_sequence_item;
    `uvm_object_utils(peripheral_vector_item)
    noc_vector_t vector_data;
    noc_vector_sample_t sampled_data;

    function new(string name = "peripheral_vector_item");
      super.new(name);
    endfunction
  endclass

  class peripheral_vector_sequence extends uvm_sequence #(peripheral_vector_item);
    `uvm_object_utils(peripheral_vector_sequence)
    int units;
    int count;

    function new(string name = "peripheral_vector_sequence");
      super.new(name);
    endfunction

    task body();
      int file_id;
      peripheral_vector_item item;
      noc_vector_t row;

      open_vectors(file_id, count);
      for (int index = 1; index <= count; index++) begin
        read_vector(file_id, index, units, row);
        item = peripheral_vector_item::type_id::create("item");
        start_item(item);
        item.vector_data = row;
        finish_item(item);
      end
      close_vectors(file_id, count);
    endtask
  endclass

  class peripheral_vector_sequencer extends uvm_sequencer #(peripheral_vector_item);
    `uvm_component_utils(peripheral_vector_sequencer)

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
  endclass

  class peripheral_vector_driver extends uvm_driver #(peripheral_vector_item);
    `uvm_component_utils(peripheral_vector_driver)
    virtual peripheral_noc_vector_interface vif;
    uvm_analysis_port #(peripheral_vector_item) expected;

    function new(string name, uvm_component parent);
      super.new(name, parent);
      expected = new("expected", this);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if (!uvm_config_db#(virtual peripheral_noc_vector_interface)::get(this, "", "vif", vif))
        `uvm_fatal("NOC", "Vector driver interface is missing")
    endfunction

    task run_phase(uvm_phase phase);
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

  class peripheral_vector_monitor extends uvm_monitor;
    `uvm_component_utils(peripheral_vector_monitor)
    virtual peripheral_noc_vector_interface vif;
    uvm_analysis_port #(peripheral_vector_item) observed;

    function new(string name, uvm_component parent);
      super.new(name, parent);
      observed = new("observed", this);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if (!uvm_config_db#(virtual peripheral_noc_vector_interface)::get(this, "", "vif", vif))
        `uvm_fatal("NOC", "Vector monitor interface is missing")
    endfunction

    task run_phase(uvm_phase phase);
      peripheral_vector_item item;
      forever begin
        @(posedge vif.sample);
        item = peripheral_vector_item::type_id::create("observed_item");
        item.sampled_data = vif.snapshot();
        observed.write(item);
      end
    endtask
  endclass

  class peripheral_vector_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(peripheral_vector_scoreboard)
    uvm_analysis_imp_expected #(peripheral_vector_item, peripheral_vector_scoreboard) expected;
    uvm_analysis_imp_observed #(peripheral_vector_item, peripheral_vector_scoreboard) observed;
    noc_vector_t pending;
    bit awaiting_sample;
    bit [7:0] compared;
    int checked;
    int units;
    int planned;

    function new(string name, uvm_component parent);
      super.new(name, parent);
      expected = new("expected", this);
      observed = new("observed", this);
    endfunction

    function void write_expected(peripheral_vector_item item);
      if (awaiting_sample)
        `uvm_fatal("NOC", "Previous vector was not observed")
      pending = item.vector_data;
      awaiting_sample = 1;
    endfunction

    function void write_observed(peripheral_vector_item item);
      noc_vector_sample_t actual;

      actual = item.sampled_data;
      if (!awaiting_sample || pending.index != actual.index || pending.unit_id != actual.unit_id ||
          pending.reset != actual.reset || pending.stimulus !== actual.stimulus)
        `uvm_fatal("NOC", "Unexpected vector on the DUT interface")
      if ((actual.response & pending.mask) !== (pending.expected & pending.mask))
        `uvm_fatal("NOC", $sformatf("Vector %0d unit %0d saw %h, expected %h, mask %h",
                                   pending.index, pending.unit_id, actual.response, pending.expected, pending.mask))
      if (pending.mask != '0)
        compared[pending.unit_id] = 1;
      checked++;
      awaiting_sample = 0;
    endfunction

    function void check_phase(uvm_phase phase);
      super.check_phase(phase);
      if (awaiting_sample || planned == 0 || checked != planned)
        `uvm_fatal("NOC", $sformatf("Expected %0d vectors, got %0d", planned, checked))
      for (int unit_id = 0; unit_id < units; unit_id++)
        if (!compared[unit_id])
          `uvm_fatal("NOC", $sformatf("No comparison for unit %0d", unit_id))
    endfunction
  endclass

  class peripheral_vector_agent extends uvm_agent;
    `uvm_component_utils(peripheral_vector_agent)
    peripheral_vector_sequencer sequencer;
    peripheral_vector_driver driver;
    peripheral_vector_monitor monitor;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      sequencer = peripheral_vector_sequencer::type_id::create("sequencer", this);
      driver = peripheral_vector_driver::type_id::create("driver", this);
      monitor = peripheral_vector_monitor::type_id::create("monitor", this);
    endfunction

    function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      driver.seq_item_port.connect(sequencer.seq_item_export);
    endfunction
  endclass

  class peripheral_vector_environment extends uvm_env;
    `uvm_component_utils(peripheral_vector_environment)
    peripheral_vector_agent agent;
    peripheral_vector_scoreboard scoreboard;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      agent = peripheral_vector_agent::type_id::create("agent", this);
      scoreboard = peripheral_vector_scoreboard::type_id::create("scoreboard", this);
    endfunction

    function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      agent.driver.expected.connect(scoreboard.expected);
      agent.monitor.observed.connect(scoreboard.observed);
    endfunction
  endclass

  virtual class peripheral_vector_test extends uvm_test;
    peripheral_vector_environment environment;
    pure virtual function int unit_count();

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      environment = peripheral_vector_environment::type_id::create("environment", this);
    endfunction

    task run_phase(uvm_phase phase);
      peripheral_vector_sequence stimulus;
      phase.raise_objection(this);
      stimulus = peripheral_vector_sequence::type_id::create("stimulus");
      stimulus.units = unit_count();
      environment.scoreboard.units = stimulus.units;
      stimulus.start(environment.agent.sequencer);
      environment.scoreboard.planned = stimulus.count;
      phase.drop_objection(this);
    endtask

    function void report_phase(uvm_phase phase);
      super.report_phase(phase);
      $display("NoC vectors PASS (%0d)", environment.scoreboard.checked);
      $display("NoC suite PASS");
    endfunction
  endclass

  class peripheral_noc_main_test extends peripheral_vector_test;
    `uvm_component_utils(peripheral_noc_main_test)

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function int unit_count();
      return 6;
    endfunction
  endclass
endpackage
