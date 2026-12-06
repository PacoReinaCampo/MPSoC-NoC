module peripheral_noc_vector_design (
  input  wire clk,
  input  wire rst,
  input  wire [2:0] unit_id,
  input  wire [95:0] stimulus,
  output wire [95:0] response
);
  wire [1:0][31:0] data_in = stimulus[63:0];
  wire [95:0] answers [0:5];
  assign response = answers[unit_id];

  if (1) begin : unit_0
    wire [1:0][31:0] data_out;
    wire [7:0] valid, last, ready, extra;
    assign ready = '0;
    assign valid[7:3] = '0;
    assign last = '0;
    assign extra = '0;
    assign data_out = '0;
    assign answers[0] = {extra, ready, last, valid, data_out};
    peripheral_arbiter_rr #(.N(3)) dut (
      .req(stimulus[66:64]),
      .en(stimulus[72]),
      .gnt(stimulus[2:0]),
      .nxt_gnt(valid[2:0])
    );
  end

  if (1) begin : unit_1
    wire [1:0][31:0] data_out;
    wire [7:0] valid, last, ready, extra;
    assign ready[7:1] = '0;
    assign valid[7:1] = '0;
    assign last[7:1] = '0;
    assign extra[7:2] = '0;
    assign data_out[1] = '0;
    assign answers[1] = {extra, ready, last, valid, data_out};
    peripheral_noc_buffer #(.DEPTH(2), .FULLPACKET(0)) dut (
      .clk(clk),
      .rst(rst),
      .in_flit(data_in[0]),
      .in_last(stimulus[72]),
      .in_valid(stimulus[64]),
      .in_ready(ready[0]),
      .out_flit(data_out[0]),
      .out_last(last[0]),
      .out_valid(valid[0]),
      .out_ready(stimulus[80]),
      .packet_size(extra[1:0])
    );
  end

  if (1) begin : unit_2
    wire [1:0][31:0] data_out;
    wire [7:0] valid, last, ready, extra;
    assign ready[7:1] = '0;
    assign valid[7:1] = '0;
    assign last[7:1] = '0;
    assign extra[7:3] = '0;
    assign data_out[1] = '0;
    assign answers[2] = {extra, ready, last, valid, data_out};
    peripheral_noc_buffer #(.DEPTH(4), .FULLPACKET(1)) dut (
      .clk(clk),
      .rst(rst),
      .in_flit(data_in[0]),
      .in_last(stimulus[72]),
      .in_valid(stimulus[64]),
      .in_ready(ready[0]),
      .out_flit(data_out[0]),
      .out_last(last[0]),
      .out_valid(valid[0]),
      .out_ready(stimulus[80]),
      .packet_size(extra[2:0])
    );
  end

  if (1) begin : unit_3
    wire [1:0][31:0] data_out;
    wire [7:0] valid, last, ready, extra;
    assign ready[7:1] = '0;
    assign valid[7:2] = '0;
    assign last[7:2] = '0;
    assign extra = '0;
    assign answers[3] = {extra, ready, last, valid, data_out};
    peripheral_noc_demux #(.CHANNELS(2), .MAPPING(64'h0000000000000200)) dut (
      .clk(clk),
      .rst(rst),
      .in_flit(data_in[0]),
      .in_last(stimulus[72]),
      .in_valid(stimulus[64]),
      .in_ready(ready[0]),
      .out_flit(data_out),
      .out_last(last[1:0]),
      .out_valid(valid[1:0]),
      .out_ready(stimulus[81:80])
    );
  end

  if (1) begin : unit_4
    wire [1:0][31:0] data_out;
    wire [7:0] valid, last, ready, extra;
    assign ready[7:2] = '0;
    assign valid[7:1] = '0;
    assign last[7:1] = '0;
    assign extra = '0;
    assign data_out[1] = '0;
    assign answers[4] = {extra, ready, last, valid, data_out};
    peripheral_noc_mux #(.CHANNELS(2)) dut (
      .clk(clk),
      .rst(rst),
      .in_flit(data_in),
      .in_last(stimulus[73:72]),
      .in_valid(stimulus[65:64]),
      .in_ready(ready[1:0]),
      .out_flit(data_out[0]),
      .out_last(last[0]),
      .out_valid(valid[0]),
      .out_ready(stimulus[80])
    );
  end

  if (1) begin : unit_5
    wire [1:0][31:0] data_out;
    wire [7:0] valid, last, ready, extra;
    assign ready[7:2] = '0;
    assign valid[7:2] = '0;
    assign last[7:1] = '0;
    assign extra = '0;
    assign data_out[1] = '0;
    assign answers[5] = {extra, ready, last, valid, data_out};
    peripheral_noc_vchannel_mux #(.CHANNELS(2)) dut (
      .clk(clk),
      .rst(rst),
      .in_flit(data_in),
      .in_last(stimulus[73:72]),
      .in_valid(stimulus[65:64]),
      .in_ready(ready[1:0]),
      .out_flit(data_out[0]),
      .out_last(last[0]),
      .out_valid(valid[1:0]),
      .out_ready(stimulus[81:80])
    );
  end

endmodule
