`timescale 1ns/1ps

module peripheral_noc_traffic_testbench;

  peripheral_noc_vector_interface vif ();
  peripheral_noc_suite_design dut (
    .clk(vif.clk), .rst(vif.rst), .unit_id(vif.unit_id), .stimulus(vif.stimulus), .response(vif.response)
  );

  import peripheral_noc_classes_router_pkg::*;

  initial begin
    peripheral_noc_router_test test_case;
    test_case = new(vif);
    test_case.run();
    $display("NoC suite PASS");
    $finish;
  end
endmodule
