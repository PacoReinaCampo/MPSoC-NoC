// Multiplex the datapath unit responses into one vector.
module peripheral_noc_vector_design (
  // Vector clock, reset, unit selection and response.
  input  wire        clk,
  input  wire        rst,
  input  wire [ 2:0] unit_id,
  input  wire [95:0] stimulus,
  output wire [95:0] response
);
  // Two stimulus words and the response indexed by unit number.
  wire [ 1:0][31:0] data_in = stimulus[63:0];
  wire [95:0]       answers                  [0:5];
  assign response = answers[unit_id];

  // Check the grant selected for the supplied requests.
  if (1) begin : gen_arbiter
    // Pack response slot 0 with data and handshake results.
    wire [1:0][31:0] data_out;
    wire [7:0]       valid;
    wire [7:0]       last;
    wire [7:0]       ready;
    wire [7:0]       extra;
    assign ready      = '0;
    assign valid[7:3] = '0;
    assign last       = '0;
    assign extra      = '0;
    assign data_out   = '0;
    assign answers[0] = {extra, ready, last, valid, data_out};
    // Map requests and grants into the vector fields.
    peripheral_arbiter_rr #(
      .N(3)
    ) u_dut (
      .req    (stimulus[66:64]),
      .en     (stimulus[72]),
      .gnt    (stimulus[2:0]),
      .nxt_gnt(valid[2:0])
    );
  end

  // Exercise a two-entry flit buffer.
  if (1) begin : gen_flit_buffer
    // Pack response slot 1 with data and handshake results.
    wire [1:0][31:0] data_out;
    wire [7:0]       valid;
    wire [7:0]       last;
    wire [7:0]       ready;
    wire [7:0]       extra;
    assign ready[7:1]  = '0;
    assign valid[7:1]  = '0;
    assign last[7:1]   = '0;
    assign extra[7:2]  = '0;
    assign data_out[1] = '0;
    assign answers[1]  = {extra, ready, last, valid, data_out};
    // Expose occupancy along with ready and valid.
    peripheral_noc_buffer #(
      .DEPTH     (2),
      .FULLPACKET(0)
    ) u_dut (
      .clk        (clk),
      .rst        (rst),
      .in_flit    (data_in[0]),
      .in_last    (stimulus[72]),
      .in_valid   (stimulus[64]),
      .in_ready   (ready[0]),
      .out_flit   (data_out[0]),
      .out_last   (last[0]),
      .out_valid  (valid[0]),
      .out_ready  (stimulus[80]),
      .packet_size(extra[1:0])
    );
  end

  // Exercise a four-entry buffer in full-packet mode.
  if (1) begin : gen_packet_buffer
    // Pack response slot 2 with data and handshake results.
    wire [1:0][31:0] data_out;
    wire [7:0]       valid;
    wire [7:0]       last;
    wire [7:0]       ready;
    wire [7:0]       extra;
    assign ready[7:1]  = '0;
    assign valid[7:1]  = '0;
    assign last[7:1]   = '0;
    assign extra[7:3]  = '0;
    assign data_out[1] = '0;
    assign answers[2]  = {extra, ready, last, valid, data_out};
    // Expose packet size with the output flit.
    peripheral_noc_buffer #(
      .DEPTH     (4),
      .FULLPACKET(1)
    ) u_dut (
      .clk        (clk),
      .rst        (rst),
      .in_flit    (data_in[0]),
      .in_last    (stimulus[72]),
      .in_valid   (stimulus[64]),
      .in_ready   (ready[0]),
      .out_flit   (data_out[0]),
      .out_last   (last[0]),
      .out_valid  (valid[0]),
      .out_ready  (stimulus[80]),
      .packet_size(extra[2:0])
    );
  end

  // Route a single input to one of two outputs.
  if (1) begin : gen_demux
    // Pack response slot 3 with data and handshake results.
    wire [1:0][31:0] data_out;
    wire [7:0]       valid;
    wire [7:0]       last;
    wire [7:0]       ready;
    wire [7:0]       extra;
    assign ready[7:1] = '0;
    assign valid[7:2] = '0;
    assign last[7:2]  = '0;
    assign extra      = '0;
    assign answers[3] = {extra, ready, last, valid, data_out};
    // Map output lanes to the response vector.
    peripheral_noc_demux #(
      .CHANNELS(2),
      .MAPPING (64'h0000000000000200)
    ) u_dut (
      .clk      (clk),
      .rst      (rst),
      .in_flit  (data_in[0]),
      .in_last  (stimulus[72]),
      .in_valid (stimulus[64]),
      .in_ready (ready[0]),
      .out_flit (data_out),
      .out_last (last[1:0]),
      .out_valid(valid[1:0]),
      .out_ready(stimulus[81:80])
    );
  end

  // Select one of two sources for the output.
  if (1) begin : gen_mux
    // Pack response slot 4 with data and handshake results.
    wire [1:0][31:0] data_out;
    wire [7:0]       valid;
    wire [7:0]       last;
    wire [7:0]       ready;
    wire [7:0]       extra;
    assign ready[7:2]  = '0;
    assign valid[7:1]  = '0;
    assign last[7:1]   = '0;
    assign extra       = '0;
    assign data_out[1] = '0;
    assign answers[4]  = {extra, ready, last, valid, data_out};
    // Collect ready bits for both sources.
    peripheral_noc_mux #(
      .CHANNELS(2)
    ) u_dut (
      .clk      (clk),
      .rst      (rst),
      .in_flit  (data_in),
      .in_last  (stimulus[73:72]),
      .in_valid (stimulus[65:64]),
      .in_ready (ready[1:0]),
      .out_flit (data_out[0]),
      .out_last (last[0]),
      .out_valid(valid[0]),
      .out_ready(stimulus[80])
    );
  end

  // Exercise virtual channel selection with independent ready bits.
  if (1) begin : gen_vchannel_mux
    // Pack response slot 5 with data and handshake results.
    wire [1:0][31:0] data_out;
    wire [7:0]       valid;
    wire [7:0]       last;
    wire [7:0]       ready;
    wire [7:0]       extra;
    assign ready[7:2]  = '0;
    assign valid[7:2]  = '0;
    assign last[7:1]   = '0;
    assign extra       = '0;
    assign data_out[1] = '0;
    assign answers[5]  = {extra, ready, last, valid, data_out};
    // Keep ready and valid independent per channel.
    peripheral_noc_vchannel_mux #(
      .CHANNELS(2)
    ) u_dut (
      .clk      (clk),
      .rst      (rst),
      .in_flit  (data_in),
      .in_last  (stimulus[73:72]),
      .in_valid (stimulus[65:64]),
      .in_ready (ready[1:0]),
      .out_flit (data_out[0]),
      .out_last (last[0]),
      .out_valid(valid[1:0]),
      .out_ready(stimulus[81:80])
    );
  end

endmodule
