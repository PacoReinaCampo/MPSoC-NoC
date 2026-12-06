library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use std.textio.all;

use work.peripheral_noc_vector_pkg.all;

entity peripheral_noc_vector_runner is
  generic (unit_count : positive range 1 to 8);
  port (
    planned : out natural := 0;
    checked : out natural := 0;
    done    : out boolean := false
    );
end peripheral_noc_vector_runner;

architecture rtl of peripheral_noc_vector_runner is
  signal clk      : std_logic := '0';
  signal rst      : std_logic := '1';
  signal unit_id  : std_logic_vector(2 downto 0) := "000";
  signal stimulus : vector_bits_t := (others => '0');
  signal response : vector_bits_t;
begin
  dut : entity work.peripheral_noc_suite_design
    port map (clk, rst, unit_id, stimulus, response);

  stimulus_process : process
    file config_file : text open read_mode is "system.vectors";
    file vector_file : text;
    variable row : line;
    variable count : positive;
    variable current : vector_t;
    variable compared : std_logic_vector(unit_count-1 downto 0) := (others => '0');

    procedure apply_vector(value : vector_t; index : positive) is
    begin
      validate_vector(value, index, unit_count);
      unit_id <= std_logic_vector(to_unsigned(value.unit_id, unit_id'length));
      rst <= '1' when value.reset = 1 else '0';
      stimulus <= value.stimulus;
      wait for 5 ns;
      assert (response and value.mask) = (value.expected and value.mask)
        report "Vector " & integer'image(index) & " unit " & integer'image(value.unit_id) &
               " saw " & to_hstring(response) & ", expected " & to_hstring(value.expected) &
               ", mask " & to_hstring(value.mask)
        severity failure;
      clk <= '1';
      wait for 5 ns;
      clk <= '0';
    end procedure;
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

    assert endfile(vector_file) report "Extra vectors in suite" severity failure;
    file_close(vector_file);
    for unit_index in compared'range loop
      assert compared(unit_index) = '1'
        report "No comparison for unit " & integer'image(unit_index) severity failure;
    end loop;
    report "NoC vectors PASS (" & integer'image(count) & ")" severity note;
    done <= true;
    wait;
  end process;
end rtl;
