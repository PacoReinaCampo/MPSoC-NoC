`include "uvm_macros.svh"

package peripheral_noc_vector_test_pkg;
  import uvm_pkg::*;

  class peripheral_noc_vector_test extends uvm_test;
    `uvm_component_utils(peripheral_noc_vector_test)

    virtual peripheral_noc_vector_interface vif;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if (!uvm_config_db#(virtual peripheral_noc_vector_interface)::get(this, "", "vif", vif))
        `uvm_fatal("NOC", "Vector interface is missing")
    endfunction

    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      vif.run_vectors();
      phase.drop_objection(this);
    endtask

    function void report_phase(uvm_phase phase);
      super.report_phase(phase);
      $display("NoC suite PASS");
    endfunction
  endclass
endpackage
