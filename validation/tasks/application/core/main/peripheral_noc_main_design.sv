// Expose the datapath design to the verification environment.
module peripheral_noc_suite_design (
  // Vector clock, reset, unit selection and response.
  input  wire        clk,
  input  wire        rst,
  input  wire [ 2:0] unit_id,
  input  wire [95:0] stimulus,
  output wire [95:0] response
);
  // Connect the NoC vector design to the test signals.
  peripheral_noc_vector_design u_dut (
    .clk     (clk),
    .rst     (rst),
    .unit_id (unit_id),
    .stimulus(stimulus),
    .response(response)
  );
endmodule
