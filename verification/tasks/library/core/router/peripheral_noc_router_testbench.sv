`timescale 1ns/1ps

module peripheral_noc_traffic_testbench;

  peripheral_noc_vector_interface vif ();
  peripheral_noc_suite_design dut (
    .clk(vif.clk), .rst(vif.rst), .unit_id(vif.unit_id), .stimulus(vif.stimulus), .response(vif.response)
  );

  initial begin
    vif.run_vectors(5);
    $display("NoC suite PASS");
    $finish;
  end
endmodule
