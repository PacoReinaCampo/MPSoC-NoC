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
--              Osvvm PERIPHERAL Testbench                                    --
--              AMBA4 AHB-Lite Bus Interface                                  --
--                                                                            --
--------------------------------------------------------------------------------
-- Copyright (c) 2022-2026 by the author(s)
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

entity peripheral_osvvm_testbench is
end entity peripheral_osvvm_testbench;

architecture test of peripheral_osvvm_testbench is
  constant BASE_ADDR : std_logic_vector(31 downto 0) := x"00000000";

  signal hclk      : std_logic := '0';
  signal hresetn   : std_logic := '0';
  signal irq       : std_logic;
  signal hsel      : std_logic := '0';
  signal haddr     : std_logic_vector(31 downto 0) := (others => '0');
  signal htrans    : std_logic_vector(1 downto 0)  := HTRANS_IDLE;
  signal hwrite    : std_logic := '0';
  signal hsize     : std_logic_vector(2 downto 0)  := HSIZE_WORD;
  signal hburst    : std_logic_vector(2 downto 0)  := HBURST_SINGLE;
  signal hprot     : std_logic_vector(3 downto 0)  := HPROT_DATA;
  signal hmastlock : std_logic := '0';
  signal hwdata    : std_logic_vector(31 downto 0) := (others => '0');
  signal hready    : std_logic := '1';
  signal hrdata    : std_logic_vector(31 downto 0);
  signal hreadyout : std_logic;
  signal hresp     : std_logic;
  signal done      : boolean := false;
begin
  hclk   <= not hclk after 5 ns when not done else '0';
  hready <= hreadyout;

  dut : entity work.peripheral_osvvm_design
    generic map (
      DIMENSIONS => 2,
      MESH_X     => 2,
      MESH_Y     => 2,
      BASE_ADDR  => BASE_ADDR
    )
    port map (
      hclk => hclk, hresetn => hresetn, irq => irq,
      hsel => hsel, haddr => haddr, htrans => htrans, hwrite => hwrite,
      hsize => hsize, hburst => hburst, hprot => hprot, hmastlock => hmastlock,
      hwdata => hwdata, hready => hready, hrdata => hrdata,
      hreadyout => hreadyout, hresp => hresp
    );

  stimulus : process
    variable cov : CovBinType(0 to 5) := (others => ONE_BIN(ONE_BIN'low));
    variable rd_v : std_logic_vector(31 downto 0);

    procedure reset_bus is
    begin
      hresetn   <= '0';
      hsel      <= '0';
      htrans    <= HTRANS_IDLE;
      hwrite    <= '0';
      haddr     <= (others => '0');
      hwdata    <= (others => '0');
      hsize     <= HSIZE_WORD;
      wait for 1 ns;
      assert hreadyout = '1' and hresp = HRESP_OKAY and irq = '0'
        report "AHB4 reset state failed" severity failure;
      wait until rising_edge(hclk);
      wait until rising_edge(hclk);
      hresetn   <= '1';
      wait until rising_edge(hclk);
    end procedure;

    procedure bus_write_sz(
      constant addr    : in std_logic_vector(31 downto 0);
      constant data    : in std_logic_vector(31 downto 0);
      constant sz      : in std_logic_vector(2 downto 0);
      constant exp_err : in boolean
    ) is
    begin
      hsel <= '1'; haddr <= addr; htrans <= HTRANS_NONSEQ; hwrite <= '1'; hsize <= sz;
      wait until rising_edge(hclk);
      hsel <= '0'; htrans <= HTRANS_IDLE; hwrite <= '0'; hwdata <= data;
      wait for 1 ns;
      if exp_err then
        assert hresp = HRESP_ERROR and hreadyout = '0'
          report "AHB4 write error cycle 1 failed" severity failure;
        wait until rising_edge(hclk);
        wait for 1 ns;
        assert hresp = HRESP_ERROR and hreadyout = '1'
          report "AHB4 write error cycle 2 failed" severity failure;
        wait until rising_edge(hclk);
      else
        assert hresp = HRESP_OKAY and hreadyout = '1'
          report "AHB4 write OK failed" severity failure;
        wait until rising_edge(hclk);
      end if;
    end procedure;

    procedure bus_write(
      constant addr    : in std_logic_vector(31 downto 0);
      constant data    : in std_logic_vector(31 downto 0);
      constant exp_err : in boolean := false
    ) is
    begin
      bus_write_sz(addr, data, HSIZE_WORD, exp_err);
    end procedure;

    procedure bus_read(
      constant addr    : in  std_logic_vector(31 downto 0);
      variable rval    : out std_logic_vector(31 downto 0);
      constant exp_err : in  boolean := false
    ) is
    begin
      hsel <= '1'; haddr <= addr; htrans <= HTRANS_NONSEQ; hwrite <= '0'; hsize <= HSIZE_WORD;
      wait until rising_edge(hclk);
      hsel <= '0'; htrans <= HTRANS_IDLE;
      wait for 1 ns;
      if exp_err then
        assert hresp = HRESP_ERROR and hreadyout = '0'
          report "AHB4 read error cycle 1 failed" severity failure;
        wait until rising_edge(hclk);
        wait for 1 ns;
        assert hresp = HRESP_ERROR and hreadyout = '1'
          report "AHB4 read error cycle 2 failed" severity failure;
        wait until rising_edge(hclk);
        rval := (others => '0');
      else
        assert hresp = HRESP_OKAY and hreadyout = '1'
          report "AHB4 read OK failed" severity failure;
        rval := hrdata;
        wait until rising_edge(hclk);
      end if;
    end procedure;

    procedure send_and_check_packet(
      constant src_tile  : in natural;
      constant dst_tile  : in natural;
      constant payload   : in std_logic_vector(31 downto 0);
      constant irq_first : in boolean
    ) is
      variable rval : std_logic_vector(31 downto 0);
      variable ok   : boolean;
    begin
      if irq_first then
        bus_write(noc_tile_addr(BASE_ADDR, dst_tile, REG_IRQ_ENABLE), x"00000001", false);
        assert irq = '0' report "IRQ must be low before arrival" severity failure;
      end if;

      bus_write(noc_tile_addr(BASE_ADDR, src_tile, REG_TX_DATA), payload, false);
      bus_write(noc_tile_addr(BASE_ADDR, src_tile, REG_TX_DEST), std_logic_vector(to_unsigned(dst_tile, 32)), false);
      bus_write(noc_tile_addr(BASE_ADDR, src_tile, REG_COMMAND), x"00000001", false);

      ok := false;
      for cyc in 0 to 100 loop
        wait until rising_edge(hclk);
        wait for 1 ns;
        if irq_first and irq = '1' then
          ok := true;
          exit;
        end if;
        bus_read(noc_tile_addr(BASE_ADDR, dst_tile, REG_STATUS), rval, false);
        if rval(1) = '1' then
          ok := true;
          exit;
        end if;
      end loop;
      assert ok report "NoC packet delivery timeout" severity failure;

      if not irq_first then
        assert irq = '0' report "IRQ must be masked when IRQ_ENABLE=0" severity failure;
        bus_write(noc_tile_addr(BASE_ADDR, dst_tile, REG_IRQ_ENABLE), x"00000001", false);
        wait for 1 ns;
      end if;
      assert irq = '1' report "IRQ must be asserted on valid RX mailbox" severity failure;

      bus_read(noc_tile_addr(BASE_ADDR, dst_tile, REG_RX_SOURCE), rval, false);
      assert rval = std_logic_vector(to_unsigned(src_tile, 32)) and irq = '1'
        report "RX_SOURCE mismatch or destructive read" severity failure;

      bus_read(noc_tile_addr(BASE_ADDR, dst_tile, REG_RX_DATA), rval, false);
      assert rval = payload report "RX_DATA payload mismatch" severity failure;
      wait for 1 ns;
      assert irq = '0' report "IRQ did not clear after RX_DATA consume" severity failure;

      bus_write(noc_tile_addr(BASE_ADDR, dst_tile, REG_IRQ_ENABLE), x"00000000", false);
    end procedure;
  begin
    init_noc_cov(cov);
    reset_bus;
    -- 1. Geometry discovery (NODE_INFO)
    bus_read(noc_tile_addr(BASE_ADDR, 0, REG_NODE_INFO), rd_v, false);
    assert rd_v = noc_exp_node_info(2, 2, 2, 1, 1, 0) report "NODE_INFO[0] mismatch" severity failure;
    bus_read(noc_tile_addr(BASE_ADDR, 3, REG_NODE_INFO), rd_v, false);
    assert rd_v = noc_exp_node_info(2, 2, 2, 1, 1, 3) report "NODE_INFO[3] mismatch" severity failure;
    mark_noc_bin(cov, COV_BIN_NODE_INFO);

    -- 2. Full & partial register R/W
    bus_write(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), x"11223344", false);
    bus_write_sz(std_logic_vector(unsigned(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA)) + 1), x"0000AA00", HSIZE_BYTE, false);
    bus_read(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), rd_v, false);
    assert rd_v = x"1122AA44" report "AHB4 byte write mismatch" severity failure;
    mark_noc_bin(cov, COV_BIN_REG_RW);
    mark_noc_bin(cov, COV_BIN_PART_WRITE);

    -- 3. Multi-hop & loopback NoC routing + interrupt verification
    send_and_check_packet(0, 3, x"DEADBEEF", true);
    send_and_check_packet(3, 0, x"CAFEBABE", false);
    send_and_check_packet(1, 1, x"13579BDF", true);
    mark_noc_bin(cov, COV_BIN_NOC_ROUTE);
    mark_noc_bin(cov, COV_BIN_IRQ);

    -- 4. Bus protocol error checks
    bus_read(noc_tile_addr(BASE_ADDR, 4, REG_TX_DATA), rd_v, true);
    bus_write(noc_tile_addr(BASE_ADDR, 0, REG_TX_DEST), x"00000004", true);
    bus_write(noc_tile_addr(BASE_ADDR, 0, REG_STATUS), x"00000001", true);
    mark_noc_bin(cov, COV_BIN_ERROR);

    assert all_noc_bins_covered(cov)
      report "OSVVM AHB4 NoC coverage incomplete" severity failure;
    report "Peripheral osvvm AHB4 NoC PASS" severity note;
    done <= true;
    finish;
    wait;
  end process;
end architecture test;
