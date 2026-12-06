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
--              TileLink TL-UL Bus Interface                                  --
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
use work.peripheral_tl_pkg.all;
use work.peripheral_osvvm_design_pkg.all;
use work.peripheral_osvvm_model_pkg.all;

entity peripheral_osvvm_testbench is
end entity peripheral_osvvm_testbench;

architecture test of peripheral_osvvm_testbench is
  signal clk       : std_logic := '0';
  signal rst_n     : std_logic := '0';
  signal a_valid   : std_logic := '0';
  signal a_ready_dut, a_ready_ref : std_logic;
  signal a_opcode  : std_logic_vector(2 downto 0)                  := TL_A_GET;
  signal a_param   : std_logic_vector(2 downto 0)                  := "000";
  signal a_size    : std_logic_vector(TL_SIZE_WIDTH - 1 downto 0)  := "10";
  signal a_source  : std_logic_vector(TL_SOURCE_WIDTH - 1 downto 0):= (others => '0');
  signal a_address : std_logic_vector(TL_ADDR_WIDTH - 1 downto 0)  := (others => '0');
  signal a_mask    : std_logic_vector(TL_MASK_WIDTH - 1 downto 0)  := (others => '0');
  signal a_data    : std_logic_vector(TL_DATA_WIDTH - 1 downto 0)  := (others => '0');
  signal a_corrupt : std_logic := '0';

  signal d_valid_dut, d_valid_ref     : std_logic;
  signal d_ready                      : std_logic := '0';
  signal d_opcode_dut, d_opcode_ref   : std_logic_vector(2 downto 0);
  signal d_param_dut, d_param_ref     : std_logic_vector(1 downto 0);
  signal d_size_dut, d_size_ref       : std_logic_vector(TL_SIZE_WIDTH - 1 downto 0);
  signal d_source_dut, d_source_ref   : std_logic_vector(TL_SOURCE_WIDTH - 1 downto 0);
  signal d_sink_dut, d_sink_ref       : std_logic;
  signal d_denied_dut, d_denied_ref   : std_logic;
  signal d_data_dut, d_data_ref       : std_logic_vector(TL_DATA_WIDTH - 1 downto 0);
  signal d_corrupt_dut, d_corrupt_ref : std_logic;
begin
  clk <= not clk after 5 ns;

  dut : entity work.peripheral_osvvm_design
    port map (
      clk => clk, rst_n => rst_n,
      a_valid => a_valid, a_ready => a_ready_dut, a_opcode => a_opcode, a_param => a_param,
      a_size => a_size, a_source => a_source, a_address => a_address, a_mask => a_mask,
      a_data => a_data, a_corrupt => a_corrupt,
      d_valid => d_valid_dut, d_ready => d_ready, d_opcode => d_opcode_dut, d_param => d_param_dut,
      d_size => d_size_dut, d_source => d_source_dut, d_sink => d_sink_dut,
      d_denied => d_denied_dut, d_data => d_data_dut, d_corrupt => d_corrupt_dut
    );

  model : entity work.peripheral_osvvm_model
    port map (
      clk => clk, rst_n => rst_n,
      a_valid => a_valid, a_ready => a_ready_ref, a_opcode => a_opcode, a_param => a_param,
      a_size => a_size, a_source => a_source, a_address => a_address, a_mask => a_mask,
      a_data => a_data, a_corrupt => a_corrupt,
      d_valid => d_valid_ref, d_ready => d_ready, d_opcode => d_opcode_ref, d_param => d_param_ref,
      d_size => d_size_ref, d_source => d_source_ref, d_sink => d_sink_ref,
      d_denied => d_denied_ref, d_data => d_data_ref, d_corrupt => d_corrupt_ref
    );

  stimulus : process
    variable cov : bus_cov_bins_t := init_bus_cov;
    procedure reset_bus is
    begin
      rst_n     <= '0';
      a_valid   <= '0';
      d_ready   <= '0';
      a_corrupt <= '0';
      wait until falling_edge(clk);
      wait until falling_edge(clk);
      rst_n <= '1';
      wait until falling_edge(clk);
    end procedure;

    procedure tl_req(
      constant opcode     : in std_logic_vector(2 downto 0);
      constant src        : in std_logic_vector(TL_SOURCE_WIDTH - 1 downto 0);
      constant addr       : in std_logic_vector(TL_ADDR_WIDTH - 1 downto 0);
      constant mask       : in std_logic_vector(TL_MASK_WIDTH - 1 downto 0);
      constant data       : in std_logic_vector(TL_DATA_WIDTH - 1 downto 0);
      constant exp_data   : in std_logic_vector(TL_DATA_WIDTH - 1 downto 0);
      constant exp_denied : in std_logic;
      constant d_stall    : in natural
    ) is
      variable exp_op : std_logic_vector(2 downto 0);
    begin
      if opcode = TL_A_GET then
        exp_op := TL_D_ACCESS_ACK_DATA;
      else
        exp_op := TL_D_ACCESS_ACK;
      end if;

      wait until falling_edge(clk);
      a_valid   <= '1';
      a_opcode  <= opcode;
      a_param   <= "000";
      a_size    <= "10";
      a_source  <= src;
      a_address <= addr;
      a_mask    <= mask;
      a_data    <= data;
      a_corrupt <= '0';
      d_ready   <= '0';
      wait until rising_edge(clk);
      while a_ready_dut /= '1' loop
        wait until rising_edge(clk);
      end loop;
      assert a_ready_dut = a_ready_ref report "TL a_ready mismatch" severity failure;

      wait until falling_edge(clk);
      a_valid <= '0';

      if d_stall > 0 then
        for s in 1 to d_stall loop
          wait until rising_edge(clk);
          assert d_valid_dut = '1' and d_valid_ref = '1'
            report "TL d_valid dropped during stall" severity failure;
        end loop;
        wait until falling_edge(clk);
      end if;
      d_ready <= '1';

      wait until rising_edge(clk);
      while d_valid_dut /= '1' loop
        wait until rising_edge(clk);
      end loop;
      assert d_valid_dut = d_valid_ref report "TL d_valid mismatch" severity failure;
      assert d_opcode_dut = exp_op and d_opcode_ref = exp_op and
             d_source_dut = src    and d_source_ref = src    and
             d_denied_dut = exp_denied and d_denied_ref = exp_denied
        report "TL Channel D meta mismatch" severity failure;
      if opcode = TL_A_GET and exp_denied = '0' then
        assert d_data_dut = exp_data and d_data_ref = exp_data
          report "TL Channel D data mismatch" severity failure;
      end if;
      wait until falling_edge(clk);
      d_ready <= '0';
    end procedure;
  begin
    reset_bus;
    tl_req(TL_A_PUT_FULL_DATA,    x"1", x"00000004", "1111", x"12345678", x"00000000", '0', 0);
    mark_bus_bin(cov, COV_BIN_FULL_WRITE);
    tl_req(TL_A_PUT_PARTIAL_DATA, x"2", x"00000004", "1010", x"AA00BB00", x"00000000", '0', 0);
    mark_bus_bin(cov, COV_BIN_PART_WRITE);
    tl_req(TL_A_GET,              x"3", x"00000004", "1111", x"00000000", x"AA34BB78", '0', 2);
    mark_bus_bin(cov, COV_BIN_READBACK);
    tl_req(TL_A_GET,              x"4", x"00000400", "1111", x"00000000", x"00000000", '1', 0);
    mark_bus_bin(cov, COV_BIN_CORNER);
    assert all_bus_bins_covered(cov)
      report "OSVVM TL coverage incomplete" severity failure;
    report "Peripheral osvvm TL template PASS" severity note;
    finish;
    wait;
  end process;
end architecture test;
