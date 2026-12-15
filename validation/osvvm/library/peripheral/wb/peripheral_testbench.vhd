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
--              WishBone B4 Bus Interface                                     --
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
use work.peripheral_wb_pkg.all;
use work.peripheral_osvvm_design_pkg.all;
use work.peripheral_osvvm_model_pkg.all;

entity peripheral_osvvm_testbench is
end entity peripheral_osvvm_testbench;

architecture test of peripheral_osvvm_testbench is
  constant BASE_ADDR : std_logic_vector(31 downto 0) := x"00000000";

  signal clk_i : std_logic := '0';
  signal rst_i : std_logic := '1';
  signal irq   : std_logic;
  signal adr_i : std_logic_vector(WB_ADDR_WIDTH-1 downto 0) := (others => '0');
  signal dat_i : std_logic_vector(WB_DATA_WIDTH-1 downto 0) := (others => '0');
  signal sel_i : std_logic_vector(WB_SEL_WIDTH-1 downto 0)  := "1111";
  signal we_i  : std_logic := '0';
  signal cyc_i : std_logic := '0';
  signal stb_i : std_logic := '0';
  signal dat_o : std_logic_vector(WB_DATA_WIDTH-1 downto 0);
  signal ack_o : std_logic;
  signal err_o : std_logic;
  signal done  : boolean := false;
begin
  clk_i <= not clk_i after 5 ns when not done else '0';

  dut : entity work.peripheral_osvvm_design
    generic map (
      DIMENSIONS => 2,
      MESH_X     => 2,
      MESH_Y     => 2,
      BASE_ADDR  => BASE_ADDR
    )
    port map (
      clk_i => clk_i, rst_i => rst_i, irq => irq,
      adr_i => adr_i, dat_i => dat_i, sel_i => sel_i, we_i => we_i,
      cyc_i => cyc_i, stb_i => stb_i, dat_o => dat_o, ack_o => ack_o, err_o => err_o
    );

  stimulus : process
    variable cov : CovBinType(0 to 5) := (others => ONE_BIN(ONE_BIN'low));
    variable rd_v : std_logic_vector(31 downto 0);

    procedure reset_bus is
    begin
      rst_i <= '1'; cyc_i <= '0'; stb_i <= '0'; we_i <= '0'; adr_i <= (others => '0'); dat_i <= (others => '0'); sel_i <= "1111";
      wait until rising_edge(clk_i);
      wait until rising_edge(clk_i);
      wait for 1 ns;
      assert ack_o = '0' and err_o = '0' and irq = '0' report "WB reset state failed" severity failure;
      rst_i <= '0';
      wait until rising_edge(clk_i);
    end procedure;

    procedure bus_write_sel(
      constant addr    : in std_logic_vector(31 downto 0);
      constant data    : in std_logic_vector(31 downto 0);
      constant sel     : in std_logic_vector(3 downto 0);
      constant exp_err : in boolean
    ) is
      variable exp_e : std_logic;
    begin
      if exp_err then exp_e := '1'; else exp_e := '0'; end if;
      adr_i <= addr; dat_i <= data; sel_i <= sel; we_i <= '1'; cyc_i <= '1'; stb_i <= '1';
      for k in 0 to 10 loop
        wait until rising_edge(clk_i);
        wait for 1 ns;
        exit when ack_o = '1' or err_o = '1';
      end loop;
      assert (ack_o xor err_o) = '1' and err_o = exp_e report "WB write resp mismatch" severity failure;
      wait until rising_edge(clk_i);
      cyc_i <= '0'; stb_i <= '0'; we_i <= '0';
      wait for 1 ns;
      assert ack_o = '0' and err_o = '0' report "WB negate failed" severity failure;
    end procedure;

    procedure bus_write(
      constant addr    : in std_logic_vector(31 downto 0);
      constant data    : in std_logic_vector(31 downto 0);
      constant exp_err : in boolean := false
    ) is
    begin
      bus_write_sel(addr, data, "1111", exp_err);
    end procedure;

    procedure bus_read(
      constant addr    : in  std_logic_vector(31 downto 0);
      variable rval    : out std_logic_vector(31 downto 0);
      constant exp_err : in  boolean := false
    ) is
      variable exp_e : std_logic;
    begin
      if exp_err then exp_e := '1'; else exp_e := '0'; end if;
      adr_i <= addr; dat_i <= (others => '0'); sel_i <= "1111"; we_i <= '0'; cyc_i <= '1'; stb_i <= '1';
      for k in 0 to 10 loop
        wait until rising_edge(clk_i);
        wait for 1 ns;
        exit when ack_o = '1' or err_o = '1';
      end loop;
      assert (ack_o xor err_o) = '1' and err_o = exp_e report "WB read resp mismatch" severity failure;
      rval := dat_o;
      wait until rising_edge(clk_i);
      cyc_i <= '0'; stb_i <= '0';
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
        wait until rising_edge(clk_i);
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
    bus_write_sel(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), x"99887766", "0011", false);
    bus_read(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), rd_v, false);
    assert rd_v = x"11227766" report "WB partial sel_i mismatch" severity failure;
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
      report "OSVVM WB NoC coverage incomplete" severity failure;
    report "Peripheral osvvm WB NoC PASS" severity note;
    done <= true;
    finish;
    wait;
  end process;
end architecture test;
