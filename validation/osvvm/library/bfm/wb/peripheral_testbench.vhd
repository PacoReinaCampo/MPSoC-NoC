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
--              WishBone B4 Bus Interface                                     --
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
use work.peripheral_wb_pkg.all;
use work.peripheral_osvvm_design_pkg.all;
use work.peripheral_osvvm_model_pkg.all;

entity peripheral_osvvm_testbench is
end entity peripheral_osvvm_testbench;

architecture test of peripheral_osvvm_testbench is
  signal wb_clk_i : std_logic := '0';
  signal wb_rst_i : std_logic := '1';
  signal wb_adr_i : std_logic_vector(WB_ADDR_WIDTH - 1 downto 0) := (others => '0');
  signal wb_dat_i : std_logic_vector(WB_DATA_WIDTH - 1 downto 0) := (others => '0');
  signal wb_sel_i : std_logic_vector(WB_SEL_WIDTH - 1 downto 0)  := (others => '0');
  signal wb_we_i  : std_logic := '0';
  signal wb_cyc_i : std_logic := '0';
  signal wb_stb_i : std_logic := '0';
  signal wb_cti_i : std_logic_vector(2 downto 0) := CTI_CLASSIC;
  signal wb_bte_i : std_logic_vector(1 downto 0) := BTE_LINEAR;

  signal wb_dat_o_dut, wb_dat_o_ref : std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
  signal wb_ack_o_dut, wb_ack_o_ref : std_logic;
  signal wb_err_o_dut, wb_err_o_ref : std_logic;
  signal wb_rty_o_dut, wb_rty_o_ref : std_logic;
begin
  wb_clk_i <= not wb_clk_i after 5 ns;

  dut : entity work.peripheral_osvvm_design
    port map (
      wb_clk_i => wb_clk_i, wb_rst_i => wb_rst_i, wb_adr_i => wb_adr_i,
      wb_dat_i => wb_dat_i, wb_sel_i => wb_sel_i, wb_we_i => wb_we_i,
      wb_cyc_i => wb_cyc_i, wb_stb_i => wb_stb_i, wb_cti_i => wb_cti_i, wb_bte_i => wb_bte_i,
      wb_dat_o => wb_dat_o_dut, wb_ack_o => wb_ack_o_dut, wb_err_o => wb_err_o_dut, wb_rty_o => wb_rty_o_dut
    );

  model : entity work.peripheral_osvvm_model
    port map (
      wb_clk_i => wb_clk_i, wb_rst_i => wb_rst_i, wb_adr_i => wb_adr_i,
      wb_dat_i => wb_dat_i, wb_sel_i => wb_sel_i, wb_we_i => wb_we_i,
      wb_cyc_i => wb_cyc_i, wb_stb_i => wb_stb_i, wb_cti_i => wb_cti_i, wb_bte_i => wb_bte_i,
      wb_dat_o => wb_dat_o_ref, wb_ack_o => wb_ack_o_ref, wb_err_o => wb_err_o_ref, wb_rty_o => wb_rty_o_ref
    );

  stimulus : process
    variable cov : bus_cov_bins_t := init_bus_cov;
    procedure reset_bus is
    begin
      wb_rst_i <= '1';
      wb_cyc_i <= '0';
      wb_stb_i <= '0';
      wb_we_i  <= '0';
      wb_cti_i <= CTI_CLASSIC;
      wb_bte_i <= BTE_LINEAR;
      wait until falling_edge(wb_clk_i);
      wait until falling_edge(wb_clk_i);
      wb_rst_i <= '0';
      wait until falling_edge(wb_clk_i);
    end procedure;

    procedure wb_write(
      constant addr    : in std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      constant data    : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant sel     : in std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
      constant exp_err : in std_logic
    ) is
    begin
      wait until falling_edge(wb_clk_i);
      wb_adr_i <= addr;
      wb_dat_i <= data;
      wb_sel_i <= sel;
      wb_we_i  <= WRITING;
      wb_cti_i <= CTI_CLASSIC;
      wb_cyc_i <= '1';
      wb_stb_i <= '1';
      wait until rising_edge(wb_clk_i);
      while wb_ack_o_dut = '0' and wb_err_o_dut = '0' loop
        wait until rising_edge(wb_clk_i);
      end loop;
      assert wb_ack_o_dut = (not exp_err) and wb_ack_o_ref = (not exp_err) and wb_err_o_dut = exp_err and wb_err_o_ref = exp_err report "WB write resp mismatch" severity failure;
      wait until falling_edge(wb_clk_i);
      wb_cyc_i <= '0';
      wb_stb_i <= '0';
      wb_we_i  <= READING;
    end procedure;

    procedure wb_read(
      constant addr     : in std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      constant exp_data : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant exp_err  : in std_logic
    ) is
    begin
      wait until falling_edge(wb_clk_i);
      wb_adr_i <= addr;
      wb_dat_i <= (others => '0');
      wb_sel_i <= "1111";
      wb_we_i  <= READING;
      wb_cti_i <= CTI_CLASSIC;
      wb_cyc_i <= '1';
      wb_stb_i <= '1';
      wait until rising_edge(wb_clk_i);
      while wb_ack_o_dut = '0' and wb_err_o_dut = '0' loop
        wait until rising_edge(wb_clk_i);
      end loop;
      assert wb_ack_o_dut = (not exp_err) and wb_ack_o_ref = (not exp_err) and
             wb_err_o_dut = exp_err and wb_err_o_ref = exp_err
        report "WB read resp mismatch" severity failure;
      if exp_err = '0' then
        assert wb_dat_o_dut = exp_data and wb_dat_o_ref = exp_data
          report "WB read data mismatch" severity failure;
      end if;
      wait until falling_edge(wb_clk_i);
      wb_cyc_i <= '0';
      wb_stb_i <= '0';
    end procedure;

    procedure wb_burst_read_3(
      constant base_addr : in std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      constant exp0      : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant exp1      : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant exp2      : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0)
    ) is
      type exp_arr_t is array (0 to 2) of std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      variable exp_a : exp_arr_t := (exp0, exp1, exp2);
    begin
      for b in 0 to 2 loop
        wait until falling_edge(wb_clk_i);
        wb_adr_i <= std_logic_vector(unsigned(base_addr) + to_unsigned(4 * b, WB_ADDR_WIDTH));
        wb_sel_i <= "1111";
        wb_we_i  <= READING;
        if b = 2 then wb_cti_i <= CTI_END_OF_BURST; else wb_cti_i <= CTI_INC_BURST; end if;
        wb_cyc_i <= '1';
        wb_stb_i <= '1';
        wait until rising_edge(wb_clk_i);
        while wb_ack_o_dut = '0' loop
          wait until rising_edge(wb_clk_i);
        end loop;
        assert wb_dat_o_dut = exp_a(b) and wb_dat_o_ref = exp_a(b) and wb_ack_o_ref = '1'
          report "WB burst read mismatch" severity failure;
      end loop;
      wait until falling_edge(wb_clk_i);
      wb_cyc_i <= '0';
      wb_stb_i <= '0';
      wb_cti_i <= CTI_CLASSIC;
    end procedure;
  begin
    reset_bus;
    wb_write(x"00000004", x"12345678", "1111", '0');
    mark_bus_bin(cov, COV_BIN_FULL_WRITE);
    wb_write(x"00000004", x"00AA00BB", "0101", '0');
    mark_bus_bin(cov, COV_BIN_PART_WRITE);
    wb_read (x"00000004", x"12AA56BB", '0');
    mark_bus_bin(cov, COV_BIN_READBACK);
    wb_read (x"00000400", x"00000000", '1');
    mark_bus_bin(cov, COV_BIN_CORNER);
    assert all_bus_bins_covered(cov)
      report "OSVVM WB coverage incomplete" severity failure;
    report "Peripheral osvvm WB template PASS" severity note;
    finish;
    wait;
  end process;
end architecture test;
