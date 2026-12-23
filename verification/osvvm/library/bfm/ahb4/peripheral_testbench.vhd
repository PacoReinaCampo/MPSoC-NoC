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
--              AMBA4 AHB-Lite Bus Interface                                  --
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
  use work.peripheral_ahb4_pkg.all;
  use work.peripheral_osvvm_design_pkg.all;
  use work.peripheral_osvvm_model_pkg.all;

-- Exercise the AHB4 targets with a common request stream.

entity peripheral_osvvm_tb is
end entity peripheral_osvvm_tb;

-- Coordinate stimulus, response checks and simulation completion.

architecture test of peripheral_osvvm_tb is

  -- AHB clock, active-low reset and transfer controls.
  signal hclk      : std_logic                     := '0';
  signal hresetn   : std_logic                     := '0';
  signal hsel      : std_logic                     := '0';
  signal haddr     : std_logic_vector(31 downto 0) := (others => '0');
  signal hwdata    : std_logic_vector(31 downto 0) := (others => '0');
  signal hwrite    : std_logic                     := '0';
  signal hsize     : std_logic_vector(2 downto 0)  := HSIZE_WORD;
  signal hburst    : std_logic_vector(2 downto 0)  := HBURST_SINGLE;
  signal hprot     : std_logic_vector(3 downto 0)  := HPROT_DATA;
  signal htrans    : std_logic_vector(1 downto 0)  := HTRANS_IDLE;
  signal hmastlock : std_logic                     := '0';
  signal hready    : std_logic                     := '1';

  -- Corresponding read data, ready and response values from both targets.
  signal hrdata_dut    : std_logic_vector(31 downto 0);
  signal hrdata_ref    : std_logic_vector(31 downto 0);
  signal hreadyout_dut : std_logic;
  signal hreadyout_ref : std_logic;
  signal hresp_dut     : std_logic;
  signal hresp_ref     : std_logic;

begin

  hclk   <= not hclk after 5 ns;
  hready <= hreadyout_dut;

  -- Connect the AHB4 device under test.
  u_dut : entity work.peripheral_osvvm_design
    port map (
      hclk      => hclk,
      hresetn   => hresetn,
      hsel      => hsel,
      haddr     => haddr,
      hwdata    => hwdata,
      hwrite    => hwrite,
      hsize     => hsize,
      hburst    => hburst,
      hprot     => hprot,
      htrans    => htrans,
      hmastlock => hmastlock,
      hready    => hready,
      hrdata    => hrdata_dut,
      hreadyout => hreadyout_dut,
      hresp     => hresp_dut
    );

  -- Apply the same bus inputs to the reference model.
  u_model : entity work.peripheral_osvvm_model
    port map (
      hclk      => hclk,
      hresetn   => hresetn,
      hsel      => hsel,
      haddr     => haddr,
      hwdata    => hwdata,
      hwrite    => hwrite,
      hsize     => hsize,
      hburst    => hburst,
      hprot     => hprot,
      htrans    => htrans,
      hmastlock => hmastlock,
      hready    => hready,
      hrdata    => hrdata_ref,
      hreadyout => hreadyout_ref,
      hresp     => hresp_ref
    );

  -- Reset the interface and exercise AHB4 transactions against the reference model.
  p_stimulus : process

    -- Accumulate functional coverage across the directed tests.
    variable cov : bus_cov_bins_t := init_bus_cov;
    -- Assert reset and initialize the bus controls before issuing requests.

    procedure reset_bus is
    begin

      hresetn <= '0';
      hsel    <= '0';
      htrans  <= HTRANS_IDLE;
      hwrite  <= '0';
      haddr   <= (others => '0');
      hwdata  <= (others => '0');
      hsize   <= HSIZE_WORD;
      wait until falling_edge(hclk);
      wait until falling_edge(hclk);
      hresetn <= '1';
      wait until falling_edge(hclk);

    end procedure reset_bus;

    -- Issue an AHB4 write and verify completion status.

    procedure ahb_write (
      -- Transfer address and associated request or response fields.
      constant ADDR     : in std_logic_vector(31 downto 0);
      constant SIZE     : in std_logic_vector(2 downto 0);
      constant DATA     : in std_logic_vector(31 downto 0);
      constant EXP_RESP : in std_logic
    ) is
    begin

      wait until falling_edge(hclk);
      hsel   <= '1';
      htrans <= HTRANS_NONSEQ;
      hwrite <= '1';
      haddr  <= ADDR;
      hsize  <= SIZE;
      wait until rising_edge(hclk);
      -- Data phase
      wait until falling_edge(hclk);
      hsel   <= '0';
      htrans <= HTRANS_IDLE;
      hwrite <= '0';
      hwdata <= DATA;
      wait until rising_edge(hclk);

      while hreadyout_dut /= '1' loop

        -- Match the reference model's completion cycle.
        a_ahb4_hreadyout : assert hreadyout_dut = hreadyout_ref
          report "AHB4 hreadyout mismatch" severity failure;
        wait until rising_edge(hclk);

      end loop;

      -- Check transfer status before interpreting returned data.
      a_ahb4_write_resp : assert hresp_dut = EXP_RESP and hresp_ref = EXP_RESP
        report "AHB4 write resp mismatch" severity failure;
      wait until falling_edge(hclk);

    end procedure ahb_write;

    -- Issue an AHB4 read and check the returned response.

    procedure ahb_read (
      -- Transfer address and associated request or response fields.
      constant ADDR     : in std_logic_vector(31 downto 0);
      constant SIZE     : in std_logic_vector(2 downto 0);
      constant EXP_DATA : in std_logic_vector(31 downto 0);
      constant EXP_RESP : in std_logic
    ) is
    begin

      wait until falling_edge(hclk);
      hsel   <= '1';
      htrans <= HTRANS_NONSEQ;
      hwrite <= '0';
      haddr  <= ADDR;
      hsize  <= SIZE;
      wait until rising_edge(hclk);
      -- Data phase
      wait until falling_edge(hclk);
      hsel   <= '0';
      htrans <= HTRANS_IDLE;
      wait until rising_edge(hclk);

      while hreadyout_dut /= '1' loop

        -- Match the reference model's completion cycle.
        a_ahb4_hreadyout : assert hreadyout_dut = hreadyout_ref
          report "AHB4 hreadyout mismatch" severity failure;
        wait until rising_edge(hclk);

      end loop;

      -- Check transfer status before interpreting returned data.
      a_ahb4_read_resp : assert hresp_dut = EXP_RESP and hresp_ref = EXP_RESP
        report "AHB4 read resp mismatch" severity failure;

      if EXP_RESP = HRESP_OKAY then
        -- Compare both returned words with the expected readback.
        a_ahb4_read_data : assert hrdata_dut = EXP_DATA and hrdata_ref = EXP_DATA
          report "AHB4 read data mismatch" severity failure;
      end if;

      wait until falling_edge(hclk);

    end procedure ahb_read;

  begin

    reset_bus;
    ahb_write(x"00000004", HSIZE_WORD, x"12345678", HRESP_OKAY);
    mark_bus_bin(cov, COV_BIN_FULL_WRITE);
    ahb_write(x"00000005", HSIZE_BYTE, x"0000EF00", HRESP_OKAY);
    mark_bus_bin(cov, COV_BIN_PART_WRITE);
    ahb_read (x"00000004", HSIZE_WORD, x"1234EF78", HRESP_OKAY);
    mark_bus_bin(cov, COV_BIN_READBACK);
    ahb_read (x"00000400", HSIZE_WORD, x"00000000", HRESP_ERROR);
    mark_bus_bin(cov, COV_BIN_CORNER);
    -- Require the minimum hit count in each bus transaction bin.
    a_osvvm_ahb4_coverage_incomplete : assert all_bus_bins_covered(cov)
      report "OSVVM AHB4 coverage incomplete" severity failure;
    report "Peripheral osvvm AHB4 template PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
