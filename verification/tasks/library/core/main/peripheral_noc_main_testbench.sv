`timescale 1ns / 1ps

// Run the datapath tests with task-based stimulus.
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

  // Execute the vector suite for the selected hardware units.
  initial begin : p_run_vectors
    u_vif.run_vectors(6);
    $display("NoC suite PASS");
    $finish;
  end
endmodule
