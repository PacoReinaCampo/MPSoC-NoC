library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;

-- Expose the router units through a shared 96-bit vector interface.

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
  signal answers : std_logic_matrix_t(0 to 4)(95 downto 0);

begin

  data_in(0) <= stimulus(31 downto 0);
  data_in(1) <= stimulus(63 downto 32);
  response   <= answers(to_integer(unsigned(unit_id)));

  -- Map test unit 0 to its response slot.

  blk_unit_0 : block

    -- Pack data and handshake results into the response for this unit.
    signal data_out         : std_logic_matrix_t(1 downto 0)(31 downto 0);
    signal valid            : std_logic_vector(7 downto 0);
    signal last             : std_logic_vector(7 downto 0);
    signal ready            : std_logic_vector(7 downto 0);
    signal extra            : std_logic_vector(7 downto 0);
    signal matrix_valid     : std_logic_matrix_t(1 downto 0)(0 downto 0);
    signal matrix_ready     : std_logic_matrix_t(1 downto 0)(0 downto 0);
    signal matrix_out_valid : std_logic_matrix_t(1 downto 0)(0 downto 0);
    signal matrix_out_ready : std_logic_matrix_t(1 downto 0)(0 downto 0);

  begin

    matrix_valid(0)(0)     <= stimulus(64);
    matrix_valid(1)(0)     <= stimulus(65);
    ready(0)               <= matrix_ready(0)(0);
    ready(1)               <= matrix_ready(1)(0);
    valid(0)               <= matrix_out_valid(0)(0);
    valid(1)               <= matrix_out_valid(1)(0);
    matrix_out_ready(0)(0) <= stimulus(80);
    matrix_out_ready(1)(0) <= stimulus(81);
    ready(7 downto 2)      <= (others => '0');
    valid(7 downto 2)      <= (others => '0');
    last(7 downto 2)       <= (others => '0');
    extra                  <= (others => '0');
    answers(0)             <= extra & ready & last & valid & data_out(1) & data_out(0);
    -- Exercise the router through this test interface.
    u_dut : entity work.peripheral_noc_router
      generic map (
        INPUTS    => 2,
        OUTPUTS   => 2,
        DESTS     => 2,
        VCHANNELS => 1
      )
      port map (
        clk       => clk,
        rst       => rst,
        in_flit   => data_in,
        in_last   => stimulus(73 downto 72),
        in_valid  => matrix_valid,
        in_ready  => matrix_ready,
        out_flit  => data_out,
        out_last  => last(1 downto 0),
        out_valid => matrix_out_valid,
        out_ready => matrix_out_ready,
        routes    => "1001"
      );

  end block blk_unit_0;

  -- Map test unit 1 to its response slot.

  blk_unit_1 : block

    -- Pack data and handshake results into the response for this unit.
    signal data_out            : std_logic_matrix_t(1 downto 0)(31 downto 0);
    signal valid               : std_logic_vector(7 downto 0);
    signal last                : std_logic_vector(7 downto 0);
    signal ready               : std_logic_vector(7 downto 0);
    signal extra               : std_logic_vector(7 downto 0);
    signal matrix_routes       : std_logic_matrix_t(0 downto 0)(1 downto 0);
    signal matrix_routes_ready : std_logic_matrix_t(0 downto 0)(1 downto 0);

  begin

    valid(1 downto 0)      <= matrix_routes(0);
    matrix_routes_ready(0) <= stimulus(81 downto 80);
    ready(7 downto 1)      <= (others => '0');
    valid(7 downto 2)      <= (others => '0');
    last(7 downto 1)       <= (others => '0');
    extra                  <= (others => '0');
    data_out(1)            <= (others => '0');
    answers(1)             <= extra & ready & last & valid & data_out(1) & data_out(0);
    -- Exercise the router input through this test interface.
    u_dut : entity work.peripheral_noc_router_input
      generic map (
        OUTPUTS   => 2,
        DESTS     => 2,
        VCHANNELS => 1
      )
      port map (
        clk       => clk,
        rst       => rst,
        in_flit   => data_in(0),
        in_last   => stimulus(72),
        in_valid  => stimulus(64 downto 64),
        in_ready  => ready(0 downto 0),
        out_flit  => data_out(0 downto 0),
        out_last  => last(0 downto 0),
        out_valid => matrix_routes,
        out_ready => matrix_routes_ready,
        routes    => "1001"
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
    valid(7 downto 2) <= (others => '0');
    last(7 downto 1)  <= (others => '0');
    extra             <= (others => '0');
    data_out(1)       <= (others => '0');
    answers(2)        <= extra & ready & last & valid & data_out(1) & data_out(0);
    -- Exercise the router lookup through this test interface.
    u_dut : entity work.peripheral_noc_router_lookup
      generic map (
        OUTPUTS => 2,
        DESTS   => 2
      )
      port map (
        clk       => clk,
        rst       => rst,
        in_flit   => data_in(0),
        in_last   => stimulus(72),
        in_valid  => stimulus(64),
        in_ready  => ready(0),
        out_flit  => data_out(0),
        out_last  => last(0),
        out_valid => valid(1 downto 0),
        out_ready => stimulus(81 downto 80),
        routes    => "1001"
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
    last(7 downto 1)  <= (others => '0');
    extra             <= (others => '0');
    data_out(1)       <= (others => '0');
    answers(3)        <= extra & ready & last & valid & data_out(1) & data_out(0);
    -- Exercise the router lookup slice through this test interface.
    u_dut : entity work.peripheral_noc_router_lookup_slice
      generic map (OUTPUTS => 2)
      port map (
        clk       => clk,
        rst       => rst,
        in_flit   => data_in(0),
        in_last   => stimulus(72),
        in_valid  => stimulus(65 downto 64),
        in_ready  => ready(0),
        out_flit  => data_out(0),
        out_last  => last(0),
        out_valid => valid(1 downto 0),
        out_ready => stimulus(81 downto 80)
      );

  end block blk_unit_3;

  -- Map test unit 4 to its response slot.

  blk_unit_4 : block
    -- Pack data and handshake results into the response for this unit.
    signal data_out            : std_logic_matrix_t(1 downto 0)(31 downto 0);
    signal valid               : std_logic_vector(7 downto 0);
    signal last                : std_logic_vector(7 downto 0);
    signal ready               : std_logic_vector(7 downto 0);
    signal extra               : std_logic_vector(7 downto 0);
    signal matrix_flit         : std_logic_3array_t(0 downto 0)(1 downto 0)(31 downto 0);
    signal matrix_last         : std_logic_matrix_t(0 downto 0)(1 downto 0);
    signal matrix_routes       : std_logic_matrix_t(0 downto 0)(1 downto 0);
    signal matrix_routes_ready : std_logic_matrix_t(0 downto 0)(1 downto 0);

  begin

    matrix_flit(0)         <= data_in;
    matrix_last(0)         <= stimulus(73 downto 72);
    matrix_routes_ready(0) <= stimulus(65 downto 64);
    ready(1 downto 0)      <= matrix_routes(0);
    ready(7 downto 2)      <= (others => '0');
    valid(7 downto 1)      <= (others => '0');
    last(7 downto 1)       <= (others => '0');
    extra                  <= (others => '0');
    data_out(1)            <= (others => '0');
    answers(4)             <= extra & ready & last & valid & data_out(1) & data_out(0);
    -- Exercise the router output through this test interface.
    u_dut : entity work.peripheral_noc_router_output
      generic map (
        INPUTS    => 2,
        VCHANNELS => 1
      )
      port map (
        clk       => clk,
        rst       => rst,
        in_flit   => matrix_flit,
        in_last   => matrix_last,
        in_valid  => matrix_routes_ready,
        in_ready  => matrix_routes,
        out_flit  => data_out(0),
        out_last  => last(0),
        out_valid => valid(0 downto 0),
        out_ready => stimulus(80 downto 80)
      );

  end block blk_unit_4;

end architecture rtl;
