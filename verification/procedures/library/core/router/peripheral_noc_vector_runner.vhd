library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use std.textio.all;
  use work.peripheral_noc_vector_pkg.all;

-- Replay file-based vectors and report progress to the testbench.

entity peripheral_noc_vector_runner is
  generic (
    -- Limit the unit IDs accepted from the vector file.
    UNIT_COUNT : positive range 1 to 8
  );
  port (
    -- Monitor the declared vector count, checked rows and completion flag.
    planned : out   natural := 0;
    checked : out   natural := 0;
    done    : out   boolean := false
  );
end entity peripheral_noc_vector_runner;

-- Drive each test vector for one clock period and compare selected output bits.

architecture rtl of peripheral_noc_vector_runner is

  -- Clock, reset and the selected unit's stimulus and response.
  signal clk      : std_logic                    := '0';
  signal rst      : std_logic                    := '1';
  signal unit_id  : std_logic_vector(2 downto 0) := "000";
  signal stimulus : vector_bits_t                := (others => '0');
  signal response : vector_bits_t;

begin

  -- Bind the selected unit to the packed test vectors.
  u_dut : entity work.peripheral_noc_suite_design
    port map (
      clk      => clk,
      rst      => rst,
      unit_id  => unit_id,
      stimulus => stimulus,
      response => response
    );

  -- Read the vector suite and track comparisons for every selected unit.
  p_stimulus : process

    file config_file : text open read_mode is "system.vectors";
    file vector_file : text;
    -- Read the vector file and track checked units.
    variable row      : line;
    variable count    : positive;
    variable current  : vector_t;
    variable compared : std_logic_vector(UNIT_COUNT - 1 downto 0) := (others => '0');

    -- Drive one vector and compare the masked response before the rising edge.

    procedure apply_vector (
      -- Vector contents and position in the input file.
      constant VALUE : vector_t;
      constant INDEX : positive
    ) is
    begin

      validate_vector(VALUE, INDEX, UNIT_COUNT);
      unit_id  <= std_logic_vector(to_unsigned(VALUE.unit_id, unit_id'length));
      rst <= '1' when VALUE.reset = 1 else '0';
      stimulus <= VALUE.stimulus;
      wait for 5 ns;
      -- Compare only the output bits selected by the vector.
      a_masked_response : assert (response and VALUE.mask) = (VALUE.expected and VALUE.mask)
        report "Vector " & integer'image(INDEX) & " unit " & integer'image(VALUE.unit_id) &
               " saw " & to_hstring(response) & ", expected " & to_hstring(VALUE.expected) &
               ", mask " & to_hstring(VALUE.mask)
        severity failure;
      clk <= '1';
      wait for 5 ns;
      clk <= '0';

    end procedure apply_vector;

  begin

    readline(config_file, row);
    file_open(vector_file, row.all, read_mode);
    readline(vector_file, row);
    read(row, count);
    planned <= count;

    for index in 1 to count loop

      readline(vector_file, row);
      read_vector(row, current);
      apply_vector(current, index);

      if current.mask /= (current.mask'range => '0') then
        compared(current.unit_id) := '1';
      end if;

      checked <= index;

    end loop;

    -- The file must contain exactly the declared number of vectors.
    a_extra_vectors_in_suite : assert endfile(vector_file)
      report "Extra vectors in suite" severity failure;
    file_close(vector_file);

    for unit_index in compared'range loop

      -- Require a nonzero comparison mask for every unit.
      a_no_comparison_for_unit : assert compared(unit_index) = '1'
        report "No comparison for unit " & integer'image(unit_index) severity failure;

    end loop;

    report "NoC vectors PASS (" & integer'image(count) & ")" severity note;
    done <= true;
    wait;

  end process p_stimulus;

end architecture rtl;
