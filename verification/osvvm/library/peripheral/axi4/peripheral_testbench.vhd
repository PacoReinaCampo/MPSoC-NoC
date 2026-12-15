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
--              AMBA4 AXI4 Bus Interface                                      --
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
use work.peripheral_axi4_pkg.all;
use work.peripheral_osvvm_design_pkg.all;
use work.peripheral_osvvm_model_pkg.all;

entity peripheral_osvvm_testbench is
end entity peripheral_osvvm_testbench;

architecture test of peripheral_osvvm_testbench is
  constant BASE_ADDR : std_logic_vector(31 downto 0) := x"00000000";

  signal aclk     : std_logic := '0';
  signal aresetn  : std_logic := '0';
  signal irq      : std_logic;
  signal awid     : std_logic_vector(3 downto 0)  := (others => '0');
  signal awaddr   : std_logic_vector(31 downto 0) := (others => '0');
  signal awlen    : std_logic_vector(7 downto 0)  := (others => '0');
  signal awsize   : std_logic_vector(2 downto 0)  := AXI_BURST_SIZE_WORD;
  signal awburst  : std_logic_vector(1 downto 0)  := AXI_BURST_TYPE_INCR;
  signal awlock   : std_logic := '0';
  signal awcache  : std_logic_vector(3 downto 0)  := (others => '0');
  signal awprot   : std_logic_vector(2 downto 0)  := (others => '0');
  signal awqos    : std_logic_vector(3 downto 0)  := (others => '0');
  signal awregion : std_logic_vector(3 downto 0)  := (others => '0');
  signal awvalid  : std_logic := '0';
  signal awready  : std_logic;
  signal wdata    : std_logic_vector(31 downto 0) := (others => '0');
  signal wstrb    : std_logic_vector(3 downto 0)  := "1111";
  signal wlast    : std_logic := '1';
  signal wvalid   : std_logic := '0';
  signal wready   : std_logic;
  signal bid      : std_logic_vector(3 downto 0);
  signal bresp    : std_logic_vector(1 downto 0);
  signal bvalid   : std_logic;
  signal bready   : std_logic := '0';
  signal arid     : std_logic_vector(3 downto 0)  := (others => '0');
  signal araddr   : std_logic_vector(31 downto 0) := (others => '0');
  signal arlen    : std_logic_vector(7 downto 0)  := (others => '0');
  signal arsize   : std_logic_vector(2 downto 0)  := AXI_BURST_SIZE_WORD;
  signal arburst  : std_logic_vector(1 downto 0)  := AXI_BURST_TYPE_INCR;
  signal arlock   : std_logic := '0';
  signal arcache  : std_logic_vector(3 downto 0)  := (others => '0');
  signal arprot   : std_logic_vector(2 downto 0)  := (others => '0');
  signal arqos    : std_logic_vector(3 downto 0)  := (others => '0');
  signal arregion : std_logic_vector(3 downto 0)  := (others => '0');
  signal arvalid  : std_logic := '0';
  signal arready  : std_logic;
  signal rid      : std_logic_vector(3 downto 0);
  signal rdata    : std_logic_vector(31 downto 0);
  signal rresp    : std_logic_vector(1 downto 0);
  signal rlast    : std_logic;
  signal rvalid   : std_logic;
  signal rready   : std_logic := '0';
  signal done     : boolean := false;
begin
  aclk <= not aclk after 5 ns when not done else '0';

  dut : entity work.peripheral_osvvm_design
    generic map (
      DIMENSIONS => 2,
      MESH_X     => 2,
      MESH_Y     => 2,
      BASE_ADDR  => BASE_ADDR
    )
    port map (
      aclk => aclk, aresetn => aresetn, irq => irq,
      awid => awid, awaddr => awaddr, awlen => awlen, awsize => awsize, awburst => awburst,
      awlock => awlock, awcache => awcache, awprot => awprot, awqos => awqos, awregion => awregion,
      awvalid => awvalid, awready => awready,
      wdata => wdata, wstrb => wstrb, wlast => wlast, wvalid => wvalid, wready => wready,
      bid => bid, bresp => bresp, bvalid => bvalid, bready => bready,
      arid => arid, araddr => araddr, arlen => arlen, arsize => arsize, arburst => arburst,
      arlock => arlock, arcache => arcache, arprot => arprot, arqos => arqos, arregion => arregion,
      arvalid => arvalid, arready => arready,
      rid => rid, rdata => rdata, rresp => rresp, rlast => rlast, rvalid => rvalid, rready => rready
    );

  stimulus : process
    variable cov : CovBinType(0 to 5) := (others => ONE_BIN(ONE_BIN'low));
    variable rd_v : std_logic_vector(31 downto 0);

    procedure reset_bus is
    begin
      aresetn <= '0'; awvalid <= '0'; wvalid <= '0'; bready <= '0'; arvalid <= '0'; rready <= '0';
      wait for 1 ns;
      assert bvalid = '0' and rvalid = '0' and irq = '0'
        report "AXI4 reset state failed" severity failure;
      wait until rising_edge(aclk);
      wait until rising_edge(aclk);
      aresetn <= '1';
      wait until rising_edge(aclk);
    end procedure;

    procedure bus_write_strb(
      constant addr     : in std_logic_vector(31 downto 0);
      constant data     : in std_logic_vector(31 downto 0);
      constant strb     : in std_logic_vector(3 downto 0);
      constant exp_resp : in std_logic_vector(1 downto 0)
    ) is
    begin
      awid <= x"5"; awaddr <= addr; awlen <= x"00"; awsize <= AXI_BURST_SIZE_WORD;
      awburst <= AXI_BURST_TYPE_INCR; awvalid <= '1';
      wdata <= data; wstrb <= strb; wlast <= '1'; wvalid <= '1'; bready <= '0';
      wait until rising_edge(aclk);
      awvalid <= '0'; wvalid <= '0';
      for k in 0 to 10 loop
        wait for 1 ns;
        exit when bvalid = '1';
        wait until rising_edge(aclk);
      end loop;
      assert bvalid = '1' and bid = x"5" and bresp = exp_resp
        report "AXI4 B channel mismatch" severity failure;
      bready <= '1';
      wait until rising_edge(aclk);
      bready <= '0';
    end procedure;

    procedure bus_write(
      constant addr    : in std_logic_vector(31 downto 0);
      constant data    : in std_logic_vector(31 downto 0);
      constant exp_err : in boolean := false
    ) is
    begin
      if exp_err then
        bus_write_strb(addr, data, "1111", AXI_RESPONSE_SLAVE_ERROR);
      else
        bus_write_strb(addr, data, "1111", AXI_RESPONSE_OKAY);
      end if;
    end procedure;

    procedure bus_read_resp(
      constant addr     : in  std_logic_vector(31 downto 0);
      variable rval     : out std_logic_vector(31 downto 0);
      constant exp_resp : in  std_logic_vector(1 downto 0)
    ) is
    begin
      arid <= x"A"; araddr <= addr; arlen <= x"00"; arsize <= AXI_BURST_SIZE_WORD;
      arburst <= AXI_BURST_TYPE_INCR; arvalid <= '1'; rready <= '0';
      wait until rising_edge(aclk);
      arvalid <= '0';
      for k in 0 to 10 loop
        wait for 1 ns;
        exit when rvalid = '1';
        wait until rising_edge(aclk);
      end loop;
      assert rvalid = '1' and rid = x"A" and rlast = '1' and rresp = exp_resp
        report "AXI4 R channel mismatch" severity failure;
      rval := rdata;
      rready <= '1';
      wait until rising_edge(aclk);
      rready <= '0';
    end procedure;

    procedure bus_read(
      constant addr    : in  std_logic_vector(31 downto 0);
      variable rval    : out std_logic_vector(31 downto 0);
      constant exp_err : in  boolean := false
    ) is
    begin
      if exp_err then
        bus_read_resp(addr, rval, AXI_RESPONSE_DECODE_ERROR);
      else
        bus_read_resp(addr, rval, AXI_RESPONSE_OKAY);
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
        wait until rising_edge(aclk);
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
    bus_write_strb(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), x"AABBCCDD", "1010", AXI_RESPONSE_OKAY);
    bus_read(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), rd_v, false);
    assert rd_v = x"AA22CC44" report "AXI4 partial wstrb mismatch" severity failure;
    mark_noc_bin(cov, COV_BIN_REG_RW);
    mark_noc_bin(cov, COV_BIN_PART_WRITE);

    -- 3. Multi-hop & loopback NoC routing + interrupt verification
    send_and_check_packet(0, 3, x"DEADBEEF", true);
    send_and_check_packet(3, 0, x"CAFEBABE", false);
    send_and_check_packet(1, 1, x"13579BDF", true);
    mark_noc_bin(cov, COV_BIN_NOC_ROUTE);
    mark_noc_bin(cov, COV_BIN_IRQ);

    -- 4. Bus protocol error checks
    bus_read_resp(noc_tile_addr(BASE_ADDR, 4, REG_TX_DATA), rd_v, AXI_RESPONSE_DECODE_ERROR);
    bus_write_strb(noc_tile_addr(BASE_ADDR, 0, REG_TX_DEST), x"00000004", "1111", AXI_RESPONSE_SLAVE_ERROR);
    bus_write_strb(noc_tile_addr(BASE_ADDR, 0, REG_STATUS), x"00000001", "1111", AXI_RESPONSE_SLAVE_ERROR);
    mark_noc_bin(cov, COV_BIN_ERROR);

    assert all_noc_bins_covered(cov)
      report "OSVVM AXI4 NoC coverage incomplete" severity failure;
    report "Peripheral osvvm AXI4 NoC PASS" severity note;
    done <= true;
    finish;
    wait;
  end process;
end architecture test;
