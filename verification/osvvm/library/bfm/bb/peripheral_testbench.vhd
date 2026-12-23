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
--              MPSoC-NoC Verification Template                               --
--              Osvvm BFM Testbench                                           --
--              openMSP430 BackBone Bus Interface                             --
--                                                                            --
--------------------------------------------------------------------------------
-- Copyright (c) 2022-2025 by the author(s)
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

library osvvm;
  use osvvm.CoveragePkg.all;
  use work.peripheral_bb_pkg.all;
  use work.peripheral_osvvm_design_pkg.all;
  use work.peripheral_osvvm_model_pkg.all;

-- Exercise the BB targets with a common request stream.

entity peripheral_osvvm_tb is
end entity peripheral_osvvm_tb;

-- Coordinate stimulus, response checks and simulation completion.

architecture test of peripheral_osvvm_tb is

  -- Peripheral clock, active-high reset and register interface.
  signal mclk     : std_logic                                    := '0';
  signal puc_rst  : std_logic                                    := '1';
  signal per_addr : std_logic_vector(BB_ADDR_WIDTH - 1 downto 0) := (others => '0');
  signal per_din  : std_logic_vector(BB_DATA_WIDTH - 1 downto 0) := (others => '0');
  signal per_en   : std_logic                                    := '0';
  signal per_we   : std_logic_vector(BB_WE_WIDTH - 1 downto 0)   := "00";

  -- Compare the two peripheral read buses under the same selection.
  signal per_dout_dut : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
  signal per_dout_ref : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);

begin

  mclk <= not mclk after 5 ns;

  -- Connect the BB device under test.
  u_dut : entity work.peripheral_osvvm_design
    generic map (BASE_ADDR => BB_BASE_ADDR)
    port map (
      mclk     => mclk,
      puc_rst  => puc_rst,
      per_addr => per_addr,
      per_din  => per_din,
      per_en   => per_en,
      per_we   => per_we,
      per_dout => per_dout_dut
    );

  -- Apply the same bus inputs to the reference model.
  u_model : entity work.peripheral_osvvm_model
    generic map (BASE_ADDR => BB_BASE_ADDR)
    port map (
      mclk     => mclk,
      puc_rst  => puc_rst,
      per_addr => per_addr,
      per_din  => per_din,
      per_en   => per_en,
      per_we   => per_we,
      per_dout => per_dout_ref
    );

  -- Reset the interface and exercise BB transactions against the reference model.
  p_stimulus : process

    -- Accumulate functional coverage across the directed tests.
    variable cov : bus_cov_bins_t := init_bus_cov;
    -- Assert reset and initialize the bus controls before issuing requests.

    procedure reset_bus is
    begin

      puc_rst  <= '1';
      per_addr <= (others => '0');
      per_din  <= (others => '0');
      per_en   <= '0';
      per_we   <= "00";
      wait until falling_edge(mclk);
      wait until falling_edge(mclk);
      puc_rst  <= '0';
      wait until falling_edge(mclk);

    end procedure reset_bus;

    -- Issue a BB write and verify completion status.

    procedure bb_write (
      -- Transfer address and associated request or response fields.
      constant ADDR : in std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
      constant VAL  : in std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
      constant WE   : in std_logic_vector(BB_WE_WIDTH - 1 downto 0)
    ) is
    begin

      wait until falling_edge(mclk);
      per_addr <= ADDR;
      per_din  <= VAL;
      per_en   <= '1';
      per_we   <= WE;
      wait for 1 ns;
      -- Neither target may drive data during a write.
      a_bb_per_dout_non_zero_during_write : assert per_dout_dut = x"0000" and per_dout_ref = x"0000"
        report "BB per_dout non-zero during write" severity failure;
      wait until rising_edge(mclk);
      wait until falling_edge(mclk);
      per_en <= '0';
      per_we <= "00";

    end procedure bb_write;

    -- Issue a BB read and check the returned response.

    procedure bb_read (
      -- Transfer address and associated request or response fields.
      constant ADDR    : in std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
      constant EXP_VAL : in std_logic_vector(BB_DATA_WIDTH - 1 downto 0)
    ) is
    begin

      wait until falling_edge(mclk);
      per_addr <= ADDR;
      per_din  <= (others => '0');
      per_en   <= '1';
      per_we   <= "00";
      wait for 1 ns;
      -- Compare both returned words with the expected readback.
      a_bb_per_dout_read : assert per_dout_dut = EXP_VAL and per_dout_ref = EXP_VAL
        report "BB per_dout read mismatch" severity failure;
      wait until rising_edge(mclk);
      wait until falling_edge(mclk);
      per_en <= '0';

    end procedure bb_read;

  begin

    reset_bus;
    bb_write(std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"1234", "11");
    mark_bus_bin(cov, COV_BIN_FULL_WRITE);
    bb_write(std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"00EF", "01");
    mark_bus_bin(cov, COV_BIN_PART_WRITE);
    bb_read (std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"12EF");
    mark_bus_bin(cov, COV_BIN_READBACK);
    bb_read ("00000000010000", x"0000");
    mark_bus_bin(cov, COV_BIN_CORNER);
    -- Require the minimum hit count in each bus transaction bin.
    a_osvvm_bb_coverage_incomplete : assert all_bus_bins_covered(cov)
      report "OSVVM BB coverage incomplete" severity failure;
    report "Peripheral osvvm BB template PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
