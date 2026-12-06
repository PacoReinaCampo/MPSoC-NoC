module peripheral_noc_vector_design (
  input  wire clk,
  input  wire rst,
  input  wire [2:0] unit_id,
  input  wire [95:0] stimulus,
  output wire [95:0] response
);
  wire [1:0][31:0] data_in = stimulus[63:0];
  wire [95:0] answers [0:4];
  assign response = answers[unit_id];

  if (1) begin : unit_0
    wire [1:0][31:0] data_out;
    wire [7:0] valid, last, ready, extra;
    wire [1:0][0:0] matrix_valid;
    wire [1:0][0:0] matrix_ready;
    wire [1:0][0:0] matrix_out_valid;
    wire [1:0][0:0] matrix_out_ready;
    assign matrix_valid = stimulus[65:64];
    assign ready[1:0] = matrix_ready;
    assign valid[1:0] = matrix_out_valid;
    assign matrix_out_ready = stimulus[81:80];
    assign ready[7:2] = '0;
    assign valid[7:2] = '0;
    assign last[7:2] = '0;
    assign extra = '0;
    assign answers[0] = {extra, ready, last, valid, data_out};
    peripheral_noc_router #(.INPUTS(2), .OUTPUTS(2), .DESTS(2), .VCHANNELS(1)) dut (
      .clk(clk),
      .rst(rst),
      .in_flit(data_in),
      .in_last(stimulus[73:72]),
      .in_valid(matrix_valid),
      .in_ready(matrix_ready),
      .out_flit(data_out),
      .out_last(last[1:0]),
      .out_valid(matrix_out_valid),
      .out_ready(matrix_out_ready),
      .ROUTES(4'b1001)
    );
  end

  if (1) begin : unit_1
    wire [1:0][31:0] data_out;
    wire [7:0] valid, last, ready, extra;
    wire [0:0][1:0] matrix_routes;
    wire [0:0][1:0] matrix_routes_ready;
    assign valid[1:0] = matrix_routes;
    assign matrix_routes_ready = stimulus[81:80];
    assign ready[7:1] = '0;
    assign valid[7:2] = '0;
    assign last[7:1] = '0;
    assign extra = '0;
    assign data_out[1] = '0;
    assign answers[1] = {extra, ready, last, valid, data_out};
    peripheral_noc_router_input #(.OUTPUTS(2), .DESTS(2), .VCHANNELS(1)) dut (
      .clk(clk),
      .rst(rst),
      .in_flit(data_in[0]),
      .in_last(stimulus[72]),
      .in_valid(stimulus[64:64]),
      .in_ready(ready[0:0]),
      .out_flit(data_out[0:0]),
      .out_last(last[0:0]),
      .out_valid(matrix_routes),
      .out_ready(matrix_routes_ready),
      .ROUTES(4'b1001)
    );
  end

  if (1) begin : unit_2
    wire [1:0][31:0] data_out;
    wire [7:0] valid, last, ready, extra;
    assign ready[7:1] = '0;
    assign valid[7:2] = '0;
    assign last[7:1] = '0;
    assign extra = '0;
    assign data_out[1] = '0;
    assign answers[2] = {extra, ready, last, valid, data_out};
    peripheral_noc_router_lookup #(.OUTPUTS(2), .DESTS(2)) dut (
      .clk(clk),
      .rst(rst),
      .in_flit(data_in[0]),
      .in_last(stimulus[72]),
      .in_valid(stimulus[64]),
      .in_ready(ready[0]),
      .out_flit(data_out[0]),
      .out_last(last[0]),
      .out_valid(valid[1:0]),
      .out_ready(stimulus[81:80]),
      .ROUTES(4'b1001)
    );
  end

  if (1) begin : unit_3
    wire [1:0][31:0] data_out;
    wire [7:0] valid, last, ready, extra;
    assign ready[7:1] = '0;
    assign valid[7:2] = '0;
    assign last[7:1] = '0;
    assign extra = '0;
    assign data_out[1] = '0;
    assign answers[3] = {extra, ready, last, valid, data_out};
    peripheral_noc_router_lookup_slice #(.OUTPUTS(2)) dut (
      .clk(clk),
      .rst(rst),
      .in_flit(data_in[0]),
      .in_last(stimulus[72]),
      .in_valid(stimulus[65:64]),
      .in_ready(ready[0]),
      .out_flit(data_out[0]),
      .out_last(last[0]),
      .out_valid(valid[1:0]),
      .out_ready(stimulus[81:80])
    );
  end

  if (1) begin : unit_4
    wire [1:0][31:0] data_out;
    wire [7:0] valid, last, ready, extra;
    wire [0:0][1:0][31:0] matrix_flit;
    wire [0:0][1:0] matrix_last;
    wire [0:0][1:0] matrix_routes;
    wire [0:0][1:0] matrix_routes_ready;
    assign matrix_flit[0] = data_in;
    assign matrix_last[0] = stimulus[73:72];
    assign matrix_routes_ready[0] = stimulus[65:64];
    assign ready[1:0] = matrix_routes;
    assign ready[7:2] = '0;
    assign valid[7:1] = '0;
    assign last[7:1] = '0;
    assign extra = '0;
    assign data_out[1] = '0;
    assign answers[4] = {extra, ready, last, valid, data_out};
    peripheral_noc_router_output #(.INPUTS(2), .VCHANNELS(1)) dut (
      .clk(clk),
      .rst(rst),
      .in_flit(matrix_flit),
      .in_last(matrix_last),
      .in_valid(matrix_routes_ready),
      .in_ready(matrix_routes),
      .out_flit(data_out[0]),
      .out_last(last[0]),
      .out_valid(valid[0:0]),
      .out_ready(stimulus[80:80])
    );
  end

endmodule
