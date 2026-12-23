library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use std.env.all;
  use std.textio.all;
  use work.peripheral_noc_vector_pkg.all;

library osvvm;
  use osvvm.CoveragePkg.all;
  use work.peripheral_noc_coverage_pkg.all;

-- Run the router unit vector suite.

entity peripheral_noc_traffic_tb is
end entity peripheral_noc_traffic_tb;

-- Coordinate stimulus, response checks and simulation completion.

architecture rtl of peripheral_noc_traffic_tb is

  -- Bound vector selection to the units in this suite.
  constant UNITS_UNDER_TEST : positive := 5;

  -- Clock, reset and the selected unit's stimulus and response.
  signal clk         : std_logic := '0';
  signal request     : vector_t  := (0, 1, (others => '0'), (others => '0'), (others => '0'));
  signal reset       : std_logic;
  signal unit_select : std_logic_vector(2 downto 0);
  signal response    : vector_bits_t;
  signal observed    : vector_sample_t;

begin

  reset       <= '1' when request.reset = 1 else '0';
  unit_select <= std_logic_vector(to_unsigned(request.unit_id, unit_select'length));
  observed    <= (to_integer(unsigned(unit_select)), reset, request.stimulus, response);

  -- Bind the selected unit to the packed test vectors.
  u_dut : entity work.peripheral_noc_suite_design
    port map (
      clk      => clk,
      rst      => reset,
      unit_id  => unit_select,
      stimulus => request.stimulus,
      response => response
    );

  -- Drive each input row and sample the response before the clock rises.
  p_run_suite : process

    file config_file : text open read_mode is "system.vectors";
    file vector_file : text;
    -- Read the suite path, vector count and individual test cases.
    variable input       : line;
    variable count       : positive;
    variable row         : vector_t;
    variable resets      : CovBinType(1 to 5) := (others => ONE_BIN(ONE_BIN'low));
    variable comparisons : CovBinType(1 to 5) := (others => ONE_BIN(ONE_BIN'low));

  begin

    readline(config_file, input);
    file_open(vector_file, input.all, read_mode);
    readline(vector_file, input);
    read(input, count);

    for unit_index in 1 to 5 loop

      resets(unit_index).BinVal(1)      := (unit_index, unit_index);
      comparisons(unit_index).BinVal(1) := (unit_index, unit_index);

    end loop;

    for index in 1 to count loop

      readline(vector_file, input);
      read_vector(input, row);
      validate_vector(row, index, UNITS_UNDER_TEST);
      request <= row;
      wait for 5 ns;

      -- Confirm unit selection and stimulus before interpreting the response.
      a_incorrect_vector_at_dut_input : assert observed.selected = row.unit_id and observed.stimulus = row.stimulus
        report "Incorrect vector at DUT input" severity failure;
      -- Compare only the output bits selected by the vector.
      a_masked_response : assert (observed.response and row.mask) = (row.expected and row.mask)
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

    -- The file must contain exactly the declared number of vectors.
    a_extra_vectors_in_suite : assert endfile(vector_file)
      report "Extra vectors in suite" severity failure;
    file_close(vector_file);
    -- Each unit must see an asserted reset.
    a_incomplete_noc_reset_coverage : assert all_bins_covered(resets)
      report "Incomplete NoC reset coverage" severity failure;
    -- Check at least one masked result for each unit.
    a_incomplete_noc_unit_coverage : assert all_bins_covered(comparisons)
      report "Incomplete NoC unit coverage" severity failure;
    report "NoC vectors PASS (" & integer'image(count) & ")" severity note;
    report "NoC suite PASS" severity note;
    finish;
    wait;

  end process p_run_suite;

end architecture rtl;
