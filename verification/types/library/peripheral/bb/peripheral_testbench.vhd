--------------------------------------------------------------------------------
--                                            __ _      _     _               --
--                                           / _(_)    | |   | |              --
--                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              --
--               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              --
--              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              --
--               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              --
--                  | |                                                       --
--                  |_|                                                       --
--                                                                            --
--                                                                            --
--              Peripheral-NTM for MPSoC                                      --
--              Neural Turing Machine for MPSoC                               --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2020-2021 by the author(s)
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
-- THE SOFTWARE.
--
--------------------------------------------------------------------------------
-- Author(s):
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use std.env.all;
use work.peripheral_types_model_pkg.all;

entity peripheral_types_testbench is
end entity peripheral_types_testbench;

architecture test of peripheral_types_testbench is
  signal clk, reset_n : std_logic := '0';
  signal left, right : unsigned(3 downto 0) := (others => '0');
  signal result, reference : unsigned(4 downto 0);
begin
  clk <= not clk after 5 ns;

  dut : entity work.peripheral_types_design
    port map (clk, reset_n, left, right, result);

  model : entity work.peripheral_types_model
    port map (clk, reset_n, left, right, reference);

  stimulus : process
    variable observation : add_case_t;
  begin
    wait until rising_edge(clk);
    assert result = 0 and reference = 0 report "Incorrect fixture reset" severity failure;
    reset_n <= '1';
    for index in cases'range loop
      wait until falling_edge(clk);
      left <= to_unsigned(cases(index).left, left'length);
      right <= to_unsigned(cases(index).right, right'length);
      wait until rising_edge(clk);
      wait for 1 ns;
      assert not is_x(std_logic_vector(result))
        report "Unknown value in the typed fixture" severity failure;
      observation := (to_integer(left), to_integer(right), to_integer(result));
      assert observation = cases(index) and reference = result
        report "Incorrect typed transaction in the adder fixture" severity failure;
    end loop;
    report "Peripheral types template PASS" severity note;
    finish;
    wait;
  end process;
end architecture test;
