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
--              AMBA4 APB4 Bus Interface                                      --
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
  use work.peripheral_apb4_pkg.all;
  use work.peripheral_osvvm_design_pkg.all;
  use work.peripheral_osvvm_model_pkg.all;

-- Exercise the APB4 interface to the NoC peripheral.

entity peripheral_osvvm_tb is
end entity peripheral_osvvm_tb;

-- Coordinate stimulus, response checks and simulation completion.

architecture test of peripheral_osvvm_tb is

  -- Base of the peripheral register space used for this test.
  constant BASE_ADDR : std_logic_vector(31 downto 0) := x"00000000";

  -- APB clock, active-low reset and transfer controls.
  signal pclk    : std_logic                     := '0';
  signal presetn : std_logic                     := '0';
  signal irq     : std_logic;
  signal psel    : std_logic                     := '0';
  signal penable : std_logic                     := '0';
  signal paddr   : std_logic_vector(31 downto 0) := (others => '0');
  signal pwrite  : std_logic                     := '0';
  signal pprot   : std_logic_vector(2 downto 0)  := PPROT_NORMAL;
  signal pwdata  : std_logic_vector(31 downto 0) := (others => '0');
  signal pstrb   : std_logic_vector(3 downto 0)  := (others => '0');
  signal prdata  : std_logic_vector(31 downto 0);
  signal pready  : std_logic;
  signal pslverr : std_logic;
  signal done    : boolean                       := false;

begin

  pclk <= not pclk after 5 ns when not done else '0';

  -- Connect the APB4 device under test.
  u_dut : entity work.peripheral_osvvm_design
    generic map (
      DIMENSIONS => 2,
      MESH_X     => 2,
      MESH_Y     => 2,
      BASE_ADDR  => BASE_ADDR
    )
    port map (
      pclk    => pclk,
      presetn => presetn,
      irq     => irq,
      psel    => psel,
      penable => penable,
      paddr   => paddr,
      pwrite  => pwrite,
      pprot   => pprot,
      pwdata  => pwdata,
      pstrb   => pstrb,
      prdata  => prdata,
      pready  => pready,
      pslverr => pslverr
    );

  -- Reset the interface and exercise APB4 register access and packet delivery.
  p_stimulus : process

    -- Accumulate functional coverage across the directed tests.
    variable cov  : CovBinType(0 to 5) := (others => ONE_BIN(ONE_BIN'low));
    variable rd_v : std_logic_vector(31 downto 0);

    -- Assert reset and initialize the bus controls before issuing requests.

    procedure reset_bus is
    begin

      presetn <= '0';
      psel    <= '0';
      penable <= '0';
      paddr   <= (others => '0');
      pwrite  <= '0';
      pwdata  <= (others => '0');
      pstrb   <= "0000";
      wait for 1 ns;
      -- Verify the idle bus response and inactive interrupt after reset.
      a_apb4_reset_state : assert pready = '0' and pslverr = PSLVERR_OKAY and irq = '0'
        report "APB4 reset state failed" severity failure;
      wait until rising_edge(pclk);
      wait until rising_edge(pclk);
      presetn <= '1';
      wait until rising_edge(pclk);

    end procedure reset_bus;

    -- Write only the register bytes enabled by the strobe.

    procedure bus_write_strb (
      -- Transfer address and associated request or response fields.
      constant ADDR    : in std_logic_vector(31 downto 0);
      constant DATA    : in std_logic_vector(31 downto 0);
      constant STRB    : in std_logic_vector(3 downto 0);
      constant EXP_ERR : in boolean
    ) is
    begin

      psel    <= '1';
      penable <= '0';
      paddr   <= ADDR;
      pwrite  <= '1';
      pwdata  <= DATA;
      pstrb   <= STRB;
      wait for 1 ns;
      -- Setup must precede completion and start without a slave error.
      a_apb4_setup : assert pready = '0' and pslverr = PSLVERR_OKAY
        report "APB4 SETUP failed" severity failure;
      wait until rising_edge(pclk);
      penable <= '1';
      wait for 1 ns;
      -- The access phase must complete with ready asserted.
      a_apb4_access_pready : assert pready = '1'
        report "APB4 ACCESS pready failed" severity failure;

      if EXP_ERR then
        -- Require a slave error for the invalid access.
        a_apb4_write_expected_pslverr : assert pslverr = PSLVERR_ERROR
          report "APB4 write expected PSLVERR" severity failure;
      else
        -- Complete the valid access without a slave error.
        a_apb4_write_unexpected_pslverr : assert pslverr = PSLVERR_OKAY
          report "APB4 write unexpected PSLVERR" severity failure;
      end if;

      wait until rising_edge(pclk);
      psel    <= '0';
      penable <= '0';
      pwrite  <= '0';

    end procedure bus_write_strb;

    -- Issue an APB4 write and verify completion status.

    procedure bus_write (
      -- Transfer address and associated request or response fields.
      constant ADDR    : in std_logic_vector(31 downto 0);
      constant DATA    : in std_logic_vector(31 downto 0);
      constant EXP_ERR : in boolean := false
    ) is
    begin

      bus_write_strb(ADDR, DATA, "1111", EXP_ERR);

    end procedure bus_write;

    -- Issue an APB4 read and check the returned response.

    procedure bus_read (
      -- Transfer address and associated request or response fields.
      constant ADDR : in  std_logic_vector(31 downto 0);
      -- Return the value read from the addressed register.
      variable rval : out std_logic_vector(31 downto 0);
      -- Expected error indication for the requested transfer.
      constant EXP_ERR : in  boolean := false
    ) is
    begin

      psel    <= '1';
      penable <= '0';
      paddr   <= ADDR;
      pwrite  <= '0';
      pstrb   <= "0000";
      wait until rising_edge(pclk);
      penable <= '1';
      wait for 1 ns;
      -- The access phase must complete with ready asserted.
      a_apb4_read_access_pready : assert pready = '1'
        report "APB4 read ACCESS pready failed" severity failure;

      if EXP_ERR then
        -- Require a slave error for the invalid access.
        a_apb4_read_expected_pslverr : assert pslverr = PSLVERR_ERROR
          report "APB4 read expected PSLVERR" severity failure;
      else
        -- Complete the valid access without a slave error.
        a_apb4_read_unexpected_pslverr : assert pslverr = PSLVERR_OKAY
          report "APB4 read unexpected PSLVERR" severity failure;
      end if;

      rval    := prdata;
      wait until rising_edge(pclk);
      psel    <= '0';
      penable <= '0';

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

        wait until rising_edge(pclk);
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
    bus_write_strb(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), x"AABBCCDD", "0101", false);
    bus_read(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), rd_v, false);
    -- Preserve bytes disabled by PSTRB.
    a_apb4_partial_pstrb : assert rd_v = x"11BB33DD"
      report "APB4 partial pstrb mismatch" severity failure;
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
    a_osvvm_apb4_noc_coverage_incomplete : assert all_noc_bins_covered(cov)
      report "OSVVM APB4 NoC coverage incomplete" severity failure;
    report "Peripheral osvvm APB4 NoC PASS" severity note;
    done <= true;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
