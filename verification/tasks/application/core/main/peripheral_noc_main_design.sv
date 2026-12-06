module peripheral_noc_suite_design (
  input  wire clk,
  input  wire rst,
  input  wire [2:0] unit_id,
  input  wire [95:0] stimulus,
  output wire [95:0] response
);
  peripheral_noc_vector_design dut (
    .clk(clk), .rst(rst), .unit_id(unit_id), .stimulus(stimulus), .response(response)
  );
endmodule
