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

-- Exercise the AHB4 interface to the NoC peripheral.

entity peripheral_osvvm_tb is
end entity peripheral_osvvm_tb;

-- Coordinate stimulus, response checks and simulation completion.

architecture test of peripheral_osvvm_tb is

  -- Base of the peripheral register space used for this test.
  constant BASE_ADDR : std_logic_vector(31 downto 0) := x"00000000";

  -- AHB clock, active-low reset and transfer controls.
  signal hclk      : std_logic                     := '0';
  signal hresetn   : std_logic                     := '0';
  signal irq       : std_logic;
  signal hsel      : std_logic                     := '0';
  signal haddr     : std_logic_vector(31 downto 0) := (others => '0');
  signal htrans    : std_logic_vector(1 downto 0)  := HTRANS_IDLE;
  signal hwrite    : std_logic                     := '0';
  signal hsize     : std_logic_vector(2 downto 0)  := HSIZE_WORD;
  signal hburst    : std_logic_vector(2 downto 0)  := HBURST_SINGLE;
  signal hprot     : std_logic_vector(3 downto 0)  := HPROT_DATA;
  signal hmastlock : std_logic                     := '0';
  signal hwdata    : std_logic_vector(31 downto 0) := (others => '0');
  signal hready    : std_logic                     := '1';
  signal hrdata    : std_logic_vector(31 downto 0);
  signal hreadyout : std_logic;
  signal hresp     : std_logic;
  signal done      : boolean                       := false;

begin

  hclk   <= not hclk after 5 ns when not done else '0';
  hready <= hreadyout;

  -- Connect the AHB4 device under test.
  u_dut : entity work.peripheral_osvvm_design
    generic map (
      DIMENSIONS => 2,
      MESH_X     => 2,
      MESH_Y     => 2,
      BASE_ADDR  => BASE_ADDR
    )
    port map (
      hclk      => hclk,
      hresetn   => hresetn,
      irq       => irq,
      hsel      => hsel,
      haddr     => haddr,
      htrans    => htrans,
      hwrite    => hwrite,
      hsize     => hsize,
      hburst    => hburst,
      hprot     => hprot,
      hmastlock => hmastlock,
      hwdata    => hwdata,
      hready    => hready,
      hrdata    => hrdata,
      hreadyout => hreadyout,
      hresp     => hresp
    );

  -- Reset the interface and exercise AHB4 register access and packet delivery.
  p_stimulus : process

    -- Accumulate functional coverage across the directed tests.
    variable cov  : CovBinType(0 to 5) := (others => ONE_BIN(ONE_BIN'low));
    variable rd_v : std_logic_vector(31 downto 0);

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
      wait for 1 ns;
      -- Verify the idle bus response and inactive interrupt after reset.
      a_ahb4_reset_state : assert hreadyout = '1' and hresp = HRESP_OKAY and irq = '0'
        report "AHB4 reset state failed" severity failure;
      wait until rising_edge(hclk);
      wait until rising_edge(hclk);
      hresetn <= '1';
      wait until rising_edge(hclk);

    end procedure reset_bus;

    -- Select the transfer width for a register write.

    procedure bus_write_sz (
      -- Transfer address and associated request or response fields.
      constant ADDR    : in std_logic_vector(31 downto 0);
      constant DATA    : in std_logic_vector(31 downto 0);
      constant SZ      : in std_logic_vector(2 downto 0);
      constant EXP_ERR : in boolean
    ) is
    begin

      hsel   <= '1';
      haddr  <= ADDR;
      htrans <= HTRANS_NONSEQ;
      hwrite <= '1';
      hsize  <= SZ;
      wait until rising_edge(hclk);
      hsel   <= '0';
      htrans <= HTRANS_IDLE;
      hwrite <= '0';
      hwdata <= DATA;
      wait for 1 ns;

      if EXP_ERR then
        -- Start the two-cycle error response with ready low.
        a_ahb4_write_error_cycle_1 : assert hresp = HRESP_ERROR and hreadyout = '0'
          report "AHB4 write error cycle 1 failed" severity failure;
        wait until rising_edge(hclk);
        wait for 1 ns;
        -- Finish the error response by raising ready.
        a_ahb4_write_error_cycle_2 : assert hresp = HRESP_ERROR and hreadyout = '1'
          report "AHB4 write error cycle 2 failed" severity failure;
        wait until rising_edge(hclk);
      else
        -- Complete the transfer with an OKAY response.
        a_ahb4_write_ok : assert hresp = HRESP_OKAY and hreadyout = '1'
          report "AHB4 write OK failed" severity failure;
        wait until rising_edge(hclk);
      end if;

    end procedure bus_write_sz;

    -- Issue an AHB4 write and verify completion status.

    procedure bus_write (
      -- Transfer address and associated request or response fields.
      constant ADDR    : in std_logic_vector(31 downto 0);
      constant DATA    : in std_logic_vector(31 downto 0);
      constant EXP_ERR : in boolean := false
    ) is
    begin

      bus_write_sz(ADDR, DATA, HSIZE_WORD, EXP_ERR);

    end procedure bus_write;

    -- Issue an AHB4 read and check the returned response.

    procedure bus_read (
      -- Transfer address and associated request or response fields.
      constant ADDR : in  std_logic_vector(31 downto 0);
      -- Return the value read from the addressed register.
      variable rval : out std_logic_vector(31 downto 0);
      -- Expected error indication for the requested transfer.
      constant EXP_ERR : in  boolean := false
    ) is
    begin

      hsel   <= '1';
      haddr  <= ADDR;
      htrans <= HTRANS_NONSEQ;
      hwrite <= '0';
      hsize  <= HSIZE_WORD;
      wait until rising_edge(hclk);
      hsel   <= '0';
      htrans <= HTRANS_IDLE;
      wait for 1 ns;

      if EXP_ERR then
        -- Start the two-cycle error response with ready low.
        a_ahb4_read_error_cycle_1 : assert hresp = HRESP_ERROR and hreadyout = '0'
          report "AHB4 read error cycle 1 failed" severity failure;
        wait until rising_edge(hclk);
        wait for 1 ns;
        -- Finish the error response by raising ready.
        a_ahb4_read_error_cycle_2 : assert hresp = HRESP_ERROR and hreadyout = '1'
          report "AHB4 read error cycle 2 failed" severity failure;
        wait until rising_edge(hclk);
        rval := (others => '0');
      else
        -- Complete the transfer with an OKAY response.
        a_ahb4_read_ok : assert hresp = HRESP_OKAY and hreadyout = '1'
          report "AHB4 read OK failed" severity failure;
        rval := hrdata;
        wait until rising_edge(hclk);
      end if;

    end procedure bus_read;

    -- Program the sender and poll the receiver before checking payload and interrupt behavior.

    procedure send_and_check_packet (
      -- Supply both endpoints, the payload and interrupt test mode.
      constant SRC_TILE  : in natural;
      constant DST_TILE  : in natural;
      constant PAYLOAD   : in std_logic_vector(31 downto 0);
      constant IRQ_FIRST : in boolean
    ) is

      -- Capture the read result for the response check.
      variable rval : std_logic_vector(31 downto 0);
      variable ok   : boolean;

    begin

      if IRQ_FIRST then
        bus_write(noc_tile_addr(BASE_ADDR, DST_TILE, REG_IRQ_ENABLE), x"00000001", false);
        -- A pending interrupt here would hide the next arrival.
        a_irq_must_be_low_before_arrival : assert irq = '0'
          report "IRQ must be low before arrival" severity failure;
      end if;

      bus_write(noc_tile_addr(BASE_ADDR, SRC_TILE, REG_TX_DATA), PAYLOAD, false);
      bus_write(noc_tile_addr(BASE_ADDR, SRC_TILE, REG_TX_DEST), std_logic_vector(to_unsigned(DST_TILE, 32)), false);
      bus_write(noc_tile_addr(BASE_ADDR, SRC_TILE, REG_COMMAND), x"00000001", false);

      ok := false;

      for cyc in 0 to 100 loop

        wait until rising_edge(hclk);
        wait for 1 ns;

        if IRQ_FIRST and irq = '1' then
          ok := true;
          exit;
        end if;

        bus_read(noc_tile_addr(BASE_ADDR, DST_TILE, REG_STATUS), rval, false);

        if rval(1) = '1' then
          ok := true;
          exit;
        end if;

      end loop;

      -- Bound the polling interval for mailbox delivery.
      a_noc_packet_delivery_timeout : assert ok
        report "NoC packet delivery timeout" severity failure;

      if not IRQ_FIRST then
        -- Keep the interrupt line idle while delivery is masked.
        a_irq_must_be_masked_when_irq_enable_0 : assert irq = '0'
          report "IRQ must be masked when IRQ_ENABLE=0" severity failure;
        bus_write(noc_tile_addr(BASE_ADDR, DST_TILE, REG_IRQ_ENABLE), x"00000001", false);
        wait for 1 ns;
      end if;

      -- Signal arrival of an enabled mailbox interrupt.
      a_irq_must_be_asserted_on_valid_rx_mailbox : assert irq = '1'
        report "IRQ must be asserted on valid RX mailbox" severity failure;

      bus_read(noc_tile_addr(BASE_ADDR, DST_TILE, REG_RX_SOURCE), rval, false);
      -- Reading the sender ID must leave the mailbox interrupt pending.
      a_rx_source_mismatch_or_destructive_read : assert rval = std_logic_vector(to_unsigned(SRC_TILE, 32))
        and irq = '1'
        report "RX_SOURCE mismatch or destructive read" severity failure;

      bus_read(noc_tile_addr(BASE_ADDR, DST_TILE, REG_RX_DATA), rval, false);
      -- Compare the received mailbox word with the transmitted payload.
      a_rx_data_payload : assert rval = PAYLOAD
        report "RX_DATA payload mismatch" severity failure;
      wait for 1 ns;
      -- Reading the payload consumes the pending interrupt.
      a_irq_did_not_clear_after_rx_data_consume : assert irq = '0'
        report "IRQ did not clear after RX_DATA consume" severity failure;

      bus_write(noc_tile_addr(BASE_ADDR, DST_TILE, REG_IRQ_ENABLE), x"00000000", false);

    end procedure send_and_check_packet;

  begin

    init_noc_cov(cov);
    reset_bus;
    -- 1. Geometry discovery (NODE_INFO)
    bus_read(noc_tile_addr(BASE_ADDR, 0, REG_NODE_INFO), rd_v, false);
    -- Check the mesh dimensions and tile ID at node 0.
    a_node_info_0 : assert rd_v = noc_exp_node_info(2, 2, 2, 1, 1, 0)
      report "NODE_INFO[0] mismatch" severity failure;
    bus_read(noc_tile_addr(BASE_ADDR, 3, REG_NODE_INFO), rd_v, false);
    -- Check the mesh dimensions and tile ID at node 3.
    a_node_info_3 : assert rd_v = noc_exp_node_info(2, 2, 2, 1, 1, 3)
      report "NODE_INFO[3] mismatch" severity failure;
    mark_noc_bin(cov, COV_BIN_NODE_INFO);

    -- 2. Full & partial register R/W
    bus_write(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), x"11223344", false);
    bus_write_sz(std_logic_vector(unsigned(noc_tile_addr(BASE_ADDR,
                                                         0, REG_TX_DATA)) + 1), x"0000AA00", HSIZE_BYTE, false);
    bus_read(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), rd_v, false);
    -- Only the addressed byte may change.
    a_ahb4_byte_write : assert rd_v = x"1122AA44"
      report "AHB4 byte write mismatch" severity failure;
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

    -- Require the minimum hit count in each NoC event bin.
    a_osvvm_ahb4_noc_coverage_incomplete : assert all_noc_bins_covered(cov)
      report "OSVVM AHB4 NoC coverage incomplete" severity failure;
    report "Peripheral osvvm AHB4 NoC PASS" severity note;
    done <= true;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
