library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.vhdl_pkg.all;

entity peripheral_noc_vector_design is
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    unit_id  : in  std_logic_vector(2 downto 0);
    stimulus : in  std_logic_vector(95 downto 0);
    response : out std_logic_vector(95 downto 0)
    );
end peripheral_noc_vector_design;

architecture rtl of peripheral_noc_vector_design is
  signal data_in : std_logic_matrix(1 downto 0)(31 downto 0);
  signal answers : std_logic_matrix(0 to 5)(95 downto 0);
begin
  data_in(0) <= stimulus(31 downto 0);
  data_in(1) <= stimulus(63 downto 32);
  response <= answers(to_integer(unsigned(unit_id)));

  unit_0 : block
    signal data_out : std_logic_matrix(1 downto 0)(31 downto 0);
    signal valid, last, ready, extra : std_logic_vector(7 downto 0);
  begin
    ready <= (others => '0');
    valid(7 downto 3) <= (others => '0');
    last <= (others => '0');
    extra <= (others => '0');
    data_out <= (others => (others => '0'));
    answers(0) <= extra & ready & last & valid & data_out(1) & data_out(0);
    dut : entity work.peripheral_arbiter_rr
      generic map (N => 3)
      port map (
        req => stimulus(66 downto 64),
        en => stimulus(72),
        gnt => stimulus(2 downto 0),
        nxt_gnt => valid(2 downto 0)
        );
  end block;

  unit_1 : block
    signal data_out : std_logic_matrix(1 downto 0)(31 downto 0);
    signal valid, last, ready, extra : std_logic_vector(7 downto 0);
  begin
    ready(7 downto 1) <= (others => '0');
    valid(7 downto 1) <= (others => '0');
    last(7 downto 1) <= (others => '0');
    extra(7 downto 2) <= (others => '0');
    data_out(1) <= (others => '0');
    answers(1) <= extra & ready & last & valid & data_out(1) & data_out(0);
    dut : entity work.peripheral_noc_buffer
      generic map (DEPTH => 2, FULLPACKET => 0)
      port map (
        clk => clk,
        rst => rst,
        in_flit => data_in(0),
        in_last => stimulus(72),
        in_valid => stimulus(64),
        in_ready => ready(0),
        out_flit => data_out(0),
        out_last => last(0),
        out_valid => valid(0),
        out_ready => stimulus(80),
        packet_size => extra(1 downto 0)
        );
  end block;

  unit_2 : block
    signal data_out : std_logic_matrix(1 downto 0)(31 downto 0);
    signal valid, last, ready, extra : std_logic_vector(7 downto 0);
  begin
    ready(7 downto 1) <= (others => '0');
    valid(7 downto 1) <= (others => '0');
    last(7 downto 1) <= (others => '0');
    extra(7 downto 3) <= (others => '0');
    data_out(1) <= (others => '0');
    answers(2) <= extra & ready & last & valid & data_out(1) & data_out(0);
    dut : entity work.peripheral_noc_buffer
      generic map (DEPTH => 4, FULLPACKET => 1)
      port map (
        clk => clk,
        rst => rst,
        in_flit => data_in(0),
        in_last => stimulus(72),
        in_valid => stimulus(64),
        in_ready => ready(0),
        out_flit => data_out(0),
        out_last => last(0),
        out_valid => valid(0),
        out_ready => stimulus(80),
        packet_size => extra(2 downto 0)
        );
  end block;

  unit_3 : block
    signal data_out : std_logic_matrix(1 downto 0)(31 downto 0);
    signal valid, last, ready, extra : std_logic_vector(7 downto 0);
  begin
    ready(7 downto 1) <= (others => '0');
    valid(7 downto 2) <= (others => '0');
    last(7 downto 2) <= (others => '0');
    extra <= (others => '0');
    answers(3) <= extra & ready & last & valid & data_out(1) & data_out(0);
    dut : entity work.peripheral_noc_demux
      generic map (CHANNELS => 2, MAPPING => x"0000000000000200")
      port map (
        clk => clk,
        rst => rst,
        in_flit => data_in(0),
        in_last => stimulus(72),
        in_valid => stimulus(64),
        in_ready => ready(0),
        out_flit => data_out,
        out_last => last(1 downto 0),
        out_valid => valid(1 downto 0),
        out_ready => stimulus(81 downto 80)
        );
  end block;

  unit_4 : block
    signal data_out : std_logic_matrix(1 downto 0)(31 downto 0);
    signal valid, last, ready, extra : std_logic_vector(7 downto 0);
  begin
    ready(7 downto 2) <= (others => '0');
    valid(7 downto 1) <= (others => '0');
    last(7 downto 1) <= (others => '0');
    extra <= (others => '0');
    data_out(1) <= (others => '0');
    answers(4) <= extra & ready & last & valid & data_out(1) & data_out(0);
    dut : entity work.peripheral_noc_mux
      generic map (CHANNELS => 2)
      port map (
        clk => clk,
        rst => rst,
        in_flit => data_in,
        in_last => stimulus(73 downto 72),
        in_valid => stimulus(65 downto 64),
        in_ready => ready(1 downto 0),
        out_flit => data_out(0),
        out_last => last(0),
        out_valid => valid(0),
        out_ready => stimulus(80)
        );
  end block;

  unit_5 : block
    signal data_out : std_logic_matrix(1 downto 0)(31 downto 0);
    signal valid, last, ready, extra : std_logic_vector(7 downto 0);
  begin
    ready(7 downto 2) <= (others => '0');
    valid(7 downto 2) <= (others => '0');
    last(7 downto 1) <= (others => '0');
    extra <= (others => '0');
    data_out(1) <= (others => '0');
    answers(5) <= extra & ready & last & valid & data_out(1) & data_out(0);
    dut : entity work.peripheral_noc_vchannel_mux
      generic map (CHANNELS => 2)
      port map (
        clk => clk,
        rst => rst,
        in_flit => data_in,
        in_last => stimulus(73 downto 72),
        in_valid => stimulus(65 downto 64),
        in_ready => ready(1 downto 0),
        out_flit => data_out(0),
        out_last => last(0),
        out_valid => valid(1 downto 0),
        out_ready => stimulus(81 downto 80)
        );
  end block;

end rtl;
