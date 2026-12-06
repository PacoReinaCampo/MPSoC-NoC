library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use std.env.all;
use std.textio.all;
use work.peripheral_noc_vector_pkg.all;
library osvvm;
use osvvm.CoveragePkg.all;
use work.peripheral_noc_coverage_pkg.all;

entity peripheral_noc_traffic_testbench is
end peripheral_noc_traffic_testbench;

architecture rtl of peripheral_noc_traffic_testbench is
  constant units_under_test : positive := 5;
  signal clk : std_logic := '0';
  signal request : vector_t := (0, 1, (others => '0'), (others => '0'), (others => '0'));
  signal reset : std_logic;
  signal unit_select : std_logic_vector(2 downto 0);
  signal response : vector_bits_t;
  signal observed : vector_sample_t;
begin
  reset <= '1' when request.reset = 1 else '0';
  unit_select <= std_logic_vector(to_unsigned(request.unit_id, unit_select'length));
  observed <= (to_integer(unsigned(unit_select)), reset, request.stimulus, response);

  dut : entity work.peripheral_noc_suite_design
    port map (clk, reset, unit_select, request.stimulus, response);

  run_suite : process
    file config_file : text open read_mode is "system.vectors";
    file vector_file : text;
    variable input : line;
    variable count : positive;
    variable row : vector_t;
    variable resets, comparisons : CovBinType(1 to 5) := (others => ONE_BIN(ONE_BIN'low));
  begin
    readline(config_file, input);
    file_open(vector_file, input.all, read_mode);
    readline(vector_file, input);
    read(input, count);
    for unit_index in 1 to 5 loop
      resets(unit_index).BinVal(1) := (unit_index, unit_index);
      comparisons(unit_index).BinVal(1) := (unit_index, unit_index);
    end loop;

    for index in 1 to count loop
      readline(vector_file, input);
      read_vector(input, row);
      validate_vector(row, index, units_under_test);
      request <= row;
      wait for 5 ns;

      assert observed.selected = row.unit_id and observed.stimulus = row.stimulus
        report "Incorrect vector at DUT input" severity failure;
      assert (observed.response and row.mask) = (row.expected and row.mask)
        report "Vector " & integer'image(index) & " unit " & integer'image(observed.selected) &
          " saw " & to_hstring(observed.response) & ", expected " & to_hstring(row.expected)
        severity failure;
      if observed.reset = '1' then
        mark_bin(resets, observed.selected + 1);
      end if;
      if row.mask /= (row.mask'range => '0') then
        mark_bin(comparisons, observed.selected + 1);
      end if;
      clk <= '1';
      wait for 5 ns;
      clk <= '0';
    end loop;

    assert endfile(vector_file) report "Extra vectors in suite" severity failure;
    file_close(vector_file);
    assert all_bins_covered(resets) report "Incomplete NoC reset coverage" severity failure;
    assert all_bins_covered(comparisons) report "Incomplete NoC unit coverage" severity failure;
    report "NoC vectors PASS (" & integer'image(count) & ")" severity note;
    report "NoC suite PASS" severity note;
    finish;
    wait;
  end process;
end rtl;
