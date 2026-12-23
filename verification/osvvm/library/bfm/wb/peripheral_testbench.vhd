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

-- Exercise the Wishbone targets with a common request stream.

entity peripheral_osvvm_tb is
end entity peripheral_osvvm_tb;

-- Coordinate stimulus, response checks and simulation completion.

architecture test of peripheral_osvvm_tb is

  -- Wishbone clock, active-high reset and cycle controls.
  signal wb_clk_i : std_logic                                    := '0';
  signal wb_rst_i : std_logic                                    := '1';
  signal wb_adr_i : std_logic_vector(WB_ADDR_WIDTH - 1 downto 0) := (others => '0');
  signal wb_dat_i : std_logic_vector(WB_DATA_WIDTH - 1 downto 0) := (others => '0');
  signal wb_sel_i : std_logic_vector(WB_SEL_WIDTH - 1 downto 0)  := (others => '0');
  signal wb_we_i  : std_logic                                    := '0';
  signal wb_cyc_i : std_logic                                    := '0';
  signal wb_stb_i : std_logic                                    := '0';
  signal wb_cti_i : std_logic_vector(2 downto 0)                 := CTI_CLASSIC;
  signal wb_bte_i : std_logic_vector(1 downto 0)                 := BTE_LINEAR;

  -- Corresponding data and termination signals for both targets.
  signal wb_dat_o_dut : std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
  signal wb_dat_o_ref : std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
  signal wb_ack_o_dut : std_logic;
  signal wb_ack_o_ref : std_logic;
  signal wb_err_o_dut : std_logic;
  signal wb_err_o_ref : std_logic;
  signal wb_rty_o_dut : std_logic;
  signal wb_rty_o_ref : std_logic;

begin

  wb_clk_i <= not wb_clk_i after 5 ns;

  -- Connect the Wishbone device under test.
  u_dut : entity work.peripheral_osvvm_design
    port map (
      wb_clk_i => wb_clk_i,
      wb_rst_i => wb_rst_i,
      wb_adr_i => wb_adr_i,
      wb_dat_i => wb_dat_i,
      wb_sel_i => wb_sel_i,
      wb_we_i  => wb_we_i,
      wb_cyc_i => wb_cyc_i,
      wb_stb_i => wb_stb_i,
      wb_cti_i => wb_cti_i,
      wb_bte_i => wb_bte_i,
      wb_dat_o => wb_dat_o_dut,
      wb_ack_o => wb_ack_o_dut,
      wb_err_o => wb_err_o_dut,
      wb_rty_o => wb_rty_o_dut
    );

  -- Apply the same bus inputs to the reference model.
  u_model : entity work.peripheral_osvvm_model
    port map (
      wb_clk_i => wb_clk_i,
      wb_rst_i => wb_rst_i,
      wb_adr_i => wb_adr_i,
      wb_dat_i => wb_dat_i,
      wb_sel_i => wb_sel_i,
      wb_we_i  => wb_we_i,
      wb_cyc_i => wb_cyc_i,
      wb_stb_i => wb_stb_i,
      wb_cti_i => wb_cti_i,
      wb_bte_i => wb_bte_i,
      wb_dat_o => wb_dat_o_ref,
      wb_ack_o => wb_ack_o_ref,
      wb_err_o => wb_err_o_ref,
      wb_rty_o => wb_rty_o_ref
    );

  -- Reset the interface and exercise Wishbone transactions against the reference model.
  p_stimulus : process

    -- Accumulate functional coverage across the directed tests.
    variable cov : bus_cov_bins_t := init_bus_cov;
    -- Assert reset and initialize the bus controls before issuing requests.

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

    end procedure reset_bus;

    -- Issue a Wishbone write and verify completion status.

    procedure wb_write (
      -- Transfer address and associated request or response fields.
      constant ADDR    : in std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      constant DATA    : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant SEL     : in std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
      constant EXP_ERR : in std_logic
    ) is
    begin

      wait until falling_edge(wb_clk_i);
      wb_adr_i <= ADDR;
      wb_dat_i <= DATA;
      wb_sel_i <= SEL;
      wb_we_i  <= WRITING;
      wb_cti_i <= CTI_CLASSIC;
      wb_cyc_i <= '1';
      wb_stb_i <= '1';
      wait until rising_edge(wb_clk_i);

      while wb_ack_o_dut = '0' and wb_err_o_dut = '0' loop

        wait until rising_edge(wb_clk_i);

      end loop;

      -- Check transfer status before interpreting returned data.
      a_wb_write_resp : assert wb_ack_o_dut = (not EXP_ERR)
        and wb_ack_o_ref = (not EXP_ERR)
        and wb_err_o_dut = EXP_ERR
        and wb_err_o_ref = EXP_ERR
        report "WB write resp mismatch" severity failure;
      wait until falling_edge(wb_clk_i);
      wb_cyc_i <= '0';
      wb_stb_i <= '0';
      wb_we_i  <= READING;

    end procedure wb_write;

    -- Issue a Wishbone read and check the returned response.

    procedure wb_read (
      -- Transfer address and associated request or response fields.
      constant ADDR     : in std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      constant EXP_DATA : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant EXP_ERR  : in std_logic
    ) is
    begin

      wait until falling_edge(wb_clk_i);
      wb_adr_i <= ADDR;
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

      -- Check transfer status before interpreting returned data.
      a_wb_read_resp : assert wb_ack_o_dut = (not EXP_ERR) and wb_ack_o_ref = (not EXP_ERR) and
             wb_err_o_dut = EXP_ERR and wb_err_o_ref = EXP_ERR
        report "WB read resp mismatch" severity failure;

      if EXP_ERR = '0' then
        -- Compare both returned words with the expected readback.
        a_wb_read_data : assert wb_dat_o_dut = EXP_DATA and wb_dat_o_ref = EXP_DATA
          report "WB read data mismatch" severity failure;
      end if;

      wait until falling_edge(wb_clk_i);
      wb_cyc_i <= '0';
      wb_stb_i <= '0';

    end procedure wb_read;

    -- Check three consecutive words in a Wishbone burst.

    procedure wb_burst_read_3 (
      -- Specify the burst start address and three expected words.
      constant BASE_ADDR : in std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      constant EXP0      : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant EXP1      : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant EXP2      : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0)
    ) is

      -- Store the expected data for each beat of a three-word burst.

      type exp_arr_t is array (0 to 2) of std_logic_vector(WB_DATA_WIDTH - 1 downto 0);

      -- Store the three expected readback values in beat order.
      variable exp_a : exp_arr_t := (EXP0, EXP1, EXP2);

    begin

      for b in 0 to 2 loop

        wait until falling_edge(wb_clk_i);
        wb_adr_i <= std_logic_vector(unsigned(BASE_ADDR) + to_unsigned(4 * b, WB_ADDR_WIDTH));
        wb_sel_i <= "1111";
        wb_we_i  <= READING;

        if b = 2 then wb_cti_i <= CTI_END_OF_BURST; else wb_cti_i <= CTI_INC_BURST; end if;

        wb_cyc_i <= '1';
        wb_stb_i <= '1';
        wait until rising_edge(wb_clk_i);

        while wb_ack_o_dut = '0' loop

          wait until rising_edge(wb_clk_i);

        end loop;

        -- Verify read data for this acknowledged burst beat.
        a_wb_burst_read : assert wb_dat_o_dut = exp_a(b) and wb_dat_o_ref = exp_a(b) and wb_ack_o_ref = '1'
          report "WB burst read mismatch" severity failure;

      end loop;

      wait until falling_edge(wb_clk_i);
      wb_cyc_i <= '0';
      wb_stb_i <= '0';
      wb_cti_i <= CTI_CLASSIC;

    end procedure wb_burst_read_3;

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
    -- Require the minimum hit count in each bus transaction bin.
    a_osvvm_wb_coverage_incomplete : assert all_bus_bins_covered(cov)
      report "OSVVM WB coverage incomplete" severity failure;
    report "Peripheral osvvm WB template PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
