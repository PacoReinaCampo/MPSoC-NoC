library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;

-- Expose the main units through a shared 96-bit vector interface.

entity peripheral_noc_vector_design is
  port (
    -- Clock, reset and the selected unit's stimulus and response.
    clk      : in    std_logic;
    rst      : in    std_logic;
    unit_id  : in    std_logic_vector(2 downto 0);
    stimulus : in    std_logic_vector(95 downto 0);
    response : out   std_logic_vector(95 downto 0)
  );
end entity peripheral_noc_vector_design;

-- Adapt packed test inputs and multiplex the selected unit response.

architecture rtl of peripheral_noc_vector_design is

  -- Unpack two 32-bit input words and select one packed response by unit ID.
  signal data_in : std_logic_matrix_t(1 downto 0)(31 downto 0);
  signal answers : std_logic_matrix_t(0 to 5)(95 downto 0);

begin

  data_in(0) <= stimulus(31 downto 0);
  data_in(1) <= stimulus(63 downto 32);
  response   <= answers(to_integer(unsigned(unit_id)));

  -- Map test unit 0 to its response slot.

  blk_unit_0 : block

    -- Pack data and handshake results into the response for this unit.
    signal data_out : std_logic_matrix_t(1 downto 0)(31 downto 0);
    signal valid    : std_logic_vector(7 downto 0);
    signal last     : std_logic_vector(7 downto 0);
    signal ready    : std_logic_vector(7 downto 0);
    signal extra    : std_logic_vector(7 downto 0);

  begin

    ready             <= (others => '0');
    valid(7 downto 3) <= (others => '0');
    last              <= (others => '0');
    extra             <= (others => '0');
    data_out          <= (others => (others => '0'));
    answers(0)        <= extra & ready & last & valid & data_out(1) & data_out(0);
    -- Exercise the round-robin arbiter with the supplied requests and grants.
    u_dut : entity work.peripheral_arbiter_rr
      generic map (N => 3)
      port map (
        req     => stimulus(66 downto 64),
        en      => stimulus(72),
        gnt     => stimulus(2 downto 0),
        nxt_gnt => valid(2 downto 0)
      );

  end block blk_unit_0;

  -- Map test unit 1 to its response slot.

  blk_unit_1 : block

    -- Pack data and handshake results into the response for this unit.
    signal data_out : std_logic_matrix_t(1 downto 0)(31 downto 0);
    signal valid    : std_logic_vector(7 downto 0);
    signal last     : std_logic_vector(7 downto 0);
    signal ready    : std_logic_vector(7 downto 0);
    signal extra    : std_logic_vector(7 downto 0);

  begin

    ready(7 downto 1) <= (others => '0');
    valid(7 downto 1) <= (others => '0');
    last(7 downto 1)  <= (others => '0');
    extra(7 downto 2) <= (others => '0');
    data_out(1)       <= (others => '0');
    answers(1)        <= extra & ready & last & valid & data_out(1) & data_out(0);
    -- Exercise the buffer through this test interface.
    u_dut : entity work.peripheral_noc_buffer
      generic map (
        DEPTH      => 2,
        FULLPACKET => 0
      )
      port map (
        clk         => clk,
        rst         => rst,
        in_flit     => data_in(0),
        in_last     => stimulus(72),
        in_valid    => stimulus(64),
        in_ready    => ready(0),
        out_flit    => data_out(0),
        out_last    => last(0),
        out_valid   => valid(0),
        out_ready   => stimulus(80),
        packet_size => extra(1 downto 0)
      );

  end block blk_unit_1;

  -- Map test unit 2 to its response slot.

  blk_unit_2 : block

    -- Pack data and handshake results into the response for this unit.
    signal data_out : std_logic_matrix_t(1 downto 0)(31 downto 0);
    signal valid    : std_logic_vector(7 downto 0);
    signal last     : std_logic_vector(7 downto 0);
    signal ready    : std_logic_vector(7 downto 0);
    signal extra    : std_logic_vector(7 downto 0);

  begin

    ready(7 downto 1) <= (others => '0');
    valid(7 downto 1) <= (others => '0');
    last(7 downto 1)  <= (others => '0');
    extra(7 downto 3) <= (others => '0');
    data_out(1)       <= (others => '0');
    answers(2)        <= extra & ready & last & valid & data_out(1) & data_out(0);
    -- Exercise the buffer through this test interface.
    u_dut : entity work.peripheral_noc_buffer
      generic map (
        DEPTH      => 4,
        FULLPACKET => 1
      )
      port map (
        clk         => clk,
        rst         => rst,
        in_flit     => data_in(0),
        in_last     => stimulus(72),
        in_valid    => stimulus(64),
        in_ready    => ready(0),
        out_flit    => data_out(0),
        out_last    => last(0),
        out_valid   => valid(0),
        out_ready   => stimulus(80),
        packet_size => extra(2 downto 0)
      );

  end block blk_unit_2;

  -- Map test unit 3 to its response slot.

  blk_unit_3 : block

    -- Pack data and handshake results into the response for this unit.
    signal data_out : std_logic_matrix_t(1 downto 0)(31 downto 0);
    signal valid    : std_logic_vector(7 downto 0);
    signal last     : std_logic_vector(7 downto 0);
    signal ready    : std_logic_vector(7 downto 0);
    signal extra    : std_logic_vector(7 downto 0);

  begin

    ready(7 downto 1) <= (others => '0');
    valid(7 downto 2) <= (others => '0');
    last(7 downto 2)  <= (others => '0');
    extra             <= (others => '0');
    answers(3)        <= extra & ready & last & valid & data_out(1) & data_out(0);
    -- Exercise the demux through this test interface.
    u_dut : entity work.peripheral_noc_demux
      generic map (
        CHANNELS => 2,
        MAPPING  => x"0000000000000200"
      )
      port map (
        clk       => clk,
        rst       => rst,
        in_flit   => data_in(0),
        in_last   => stimulus(72),
        in_valid  => stimulus(64),
        in_ready  => ready(0),
        out_flit  => data_out,
        out_last  => last(1 downto 0),
        out_valid => valid(1 downto 0),
        out_ready => stimulus(81 downto 80)
      );

  end block blk_unit_3;

  -- Map test unit 4 to its response slot.

  blk_unit_4 : block

    -- Pack data and handshake results into the response for this unit.
    signal data_out : std_logic_matrix_t(1 downto 0)(31 downto 0);
    signal valid    : std_logic_vector(7 downto 0);
    signal last     : std_logic_vector(7 downto 0);
    signal ready    : std_logic_vector(7 downto 0);
    signal extra    : std_logic_vector(7 downto 0);

  begin

    ready(7 downto 2) <= (others => '0');
    valid(7 downto 1) <= (others => '0');
    last(7 downto 1)  <= (others => '0');
    extra             <= (others => '0');
    data_out(1)       <= (others => '0');
    answers(4)        <= extra & ready & last & valid & data_out(1) & data_out(0);
    -- Exercise the mux through this test interface.
    u_dut : entity work.peripheral_noc_mux
      generic map (CHANNELS => 2)
      port map (
        clk       => clk,
        rst       => rst,
        in_flit   => data_in,
        in_last   => stimulus(73 downto 72),
        in_valid  => stimulus(65 downto 64),
        in_ready  => ready(1 downto 0),
        out_flit  => data_out(0),
        out_last  => last(0),
        out_valid => valid(0),
        out_ready => stimulus(80)
      );

  end block blk_unit_4;

  -- Map test unit 5 to its response slot.

  blk_unit_5 : block
    -- Pack data and handshake results into the response for this unit.
    signal data_out : std_logic_matrix_t(1 downto 0)(31 downto 0);
    signal valid    : std_logic_vector(7 downto 0);
    signal last     : std_logic_vector(7 downto 0);
    signal ready    : std_logic_vector(7 downto 0);
    signal extra    : std_logic_vector(7 downto 0);

  begin

    ready(7 downto 2) <= (others => '0');
    valid(7 downto 2) <= (others => '0');
    last(7 downto 1)  <= (others => '0');
    extra             <= (others => '0');
    data_out(1)       <= (others => '0');
    answers(5)        <= extra & ready & last & valid & data_out(1) & data_out(0);
    -- Exercise the vchannel mux through this test interface.
    u_dut : entity work.peripheral_noc_vchannel_mux
      generic map (CHANNELS => 2)
      port map (
        clk       => clk,
        rst       => rst,
        in_flit   => data_in,
        in_last   => stimulus(73 downto 72),
        in_valid  => stimulus(65 downto 64),
        in_ready  => ready(1 downto 0),
        out_flit  => data_out(0),
        out_last  => last(0),
        out_valid => valid(1 downto 0),
        out_ready => stimulus(81 downto 80)
      );

  end block blk_unit_5;

end architecture rtl;
