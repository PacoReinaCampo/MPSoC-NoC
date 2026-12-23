`timescale 1ns / 1ps

// Run the router tests with class-based stimulus.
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

  import peripheral_noc_classes_router_pkg::*;

  // Execute the vector suite for the selected hardware units.
  initial begin : p_run_vectors
    // Test object bound to the hardware interface.
    peripheral_noc_router_test test_case;
    test_case = new(u_vif);
    test_case.run();
    $display("NoC suite PASS");
    $finish;
  end
endmodule
