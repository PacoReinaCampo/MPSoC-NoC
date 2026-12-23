`timescale 1ns / 1ps

// Run the datapath tests with the UVM environment.
module peripheral_noc_traffic_tb;

  // Share the interface between stimulus and the design.
  peripheral_noc_vector_interface u_vif ();
  // Connect the NoC suite design to the test signals.
  peripheral_noc_suite_design u_dut (
    .clk     (u_vif.clk),
    .rst     (u_vif.rst),
    .unit_id (u_vif.unit_id),
    .stimulus(u_vif.stimulus),
    .response(u_vif.response)
  );

  import uvm_pkg::*;
  import peripheral_noc_uvm_vector_pkg::*;

  // Publish the interface handle and start the UVM test.
  initial begin : p_run_uvm
    // Factory registration for the selected test.
    uvm_object_wrapper test_type;
    test_type = peripheral_noc_main_test::get_type();
    uvm_config_db#(virtual peripheral_noc_vector_interface)::set(null, "uvm_test_top.*", "vif", u_vif);
    run_test(test_type.get_type_name());
  end
endmodule
