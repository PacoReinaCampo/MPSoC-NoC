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

-- Exercise the Wishbone interface to the NoC peripheral.

entity peripheral_osvvm_tb is
end entity peripheral_osvvm_tb;

-- Coordinate stimulus, response checks and simulation completion.

architecture test of peripheral_osvvm_tb is

  -- Base of the peripheral register space used for this test.
  constant BASE_ADDR : std_logic_vector(31 downto 0) := x"00000000";

  -- Wishbone clock, active-high reset and bus transactions.
  signal clk_i : std_logic                                    := '0';
  signal rst_i : std_logic                                    := '1';
  signal irq   : std_logic;
  signal adr_i : std_logic_vector(WB_ADDR_WIDTH - 1 downto 0) := (others => '0');
  signal dat_i : std_logic_vector(WB_DATA_WIDTH - 1 downto 0) := (others => '0');
  signal sel_i : std_logic_vector(WB_SEL_WIDTH - 1 downto 0)  := "1111";
  signal we_i  : std_logic                                    := '0';
  signal cyc_i : std_logic                                    := '0';
  signal stb_i : std_logic                                    := '0';
  signal dat_o : std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
  signal ack_o : std_logic;
  signal err_o : std_logic;
  signal done  : boolean                                      := false;

begin

  clk_i <= not clk_i after 5 ns when not done else '0';

  -- Connect the Wishbone device under test.
  u_dut : entity work.peripheral_osvvm_design
    generic map (
      DIMENSIONS => 2,
      MESH_X     => 2,
      MESH_Y     => 2,
      BASE_ADDR  => BASE_ADDR
    )
    port map (
      clk_i => clk_i,
      rst_i => rst_i,
      irq   => irq,
      adr_i => adr_i,
      dat_i => dat_i,
      sel_i => sel_i,
      we_i  => we_i,
      cyc_i => cyc_i,
      stb_i => stb_i,
      dat_o => dat_o,
      ack_o => ack_o,
      err_o => err_o
    );

  -- Reset the interface and exercise Wishbone register access and packet delivery.
  p_stimulus : process

    -- Accumulate functional coverage across the directed tests.
    variable cov  : CovBinType(0 to 5) := (others => ONE_BIN(ONE_BIN'low));
    variable rd_v : std_logic_vector(31 downto 0);

    -- Assert reset and initialize the bus controls before issuing requests.

    procedure reset_bus is
    begin

      rst_i <= '1';
      cyc_i <= '0';
      stb_i <= '0';
      we_i  <= '0';
      adr_i <= (others => '0');
      dat_i <= (others => '0');
      sel_i <= "1111";
      wait until rising_edge(clk_i);
      wait until rising_edge(clk_i);
      wait for 1 ns;
      -- Verify the idle bus response and inactive interrupt after reset.
      a_wb_reset_state : assert ack_o = '0' and err_o = '0' and irq = '0'
        report "WB reset state failed" severity failure;
      rst_i <= '0';
      wait until rising_edge(clk_i);

    end procedure reset_bus;

    -- Use the lane select bits to update part of the register.

    procedure bus_write_sel (
      -- Transfer address and associated request or response fields.
      constant ADDR    : in std_logic_vector(31 downto 0);
      constant DATA    : in std_logic_vector(31 downto 0);
      constant SEL     : in std_logic_vector(3 downto 0);
      constant EXP_ERR : in boolean
    ) is

      -- Represent the expected error as a bus signal level.
      variable exp_e : std_logic;

    begin

      if EXP_ERR then exp_e := '1'; else exp_e := '0'; end if;

      adr_i <= ADDR;
      dat_i <= DATA;
      sel_i <= SEL;
      we_i  <= '1';
      cyc_i <= '1';
      stb_i <= '1';

      for k in 0 to 10 loop

        wait until rising_edge(clk_i);
        wait for 1 ns;
        exit when ack_o = '1' or err_o = '1';

      end loop;

      -- Check transfer status before interpreting returned data.
      a_wb_write_resp : assert (ack_o xor err_o) = '1' and err_o = exp_e
        report "WB write resp mismatch" severity failure;
      wait until rising_edge(clk_i);
      cyc_i <= '0';
      stb_i <= '0';
      we_i  <= '0';
      wait for 1 ns;
      -- Drop both termination signals at the end of the cycle.
      a_wb_negate : assert ack_o = '0' and err_o = '0'
        report "WB negate failed" severity failure;

    end procedure bus_write_sel;

    -- Issue a Wishbone write and verify completion status.

    procedure bus_write (
      -- Transfer address and associated request or response fields.
      constant ADDR    : in std_logic_vector(31 downto 0);
      constant DATA    : in std_logic_vector(31 downto 0);
      constant EXP_ERR : in boolean := false
    ) is
    begin

      bus_write_sel(ADDR, DATA, "1111", EXP_ERR);

    end procedure bus_write;

    -- Issue a Wishbone read and check the returned response.

    procedure bus_read (
      -- Transfer address and associated request or response fields.
      constant ADDR : in  std_logic_vector(31 downto 0);
      -- Return the value read from the addressed register.
      variable rval : out std_logic_vector(31 downto 0);
      -- Expected error indication for the requested transfer.
      constant EXP_ERR : in  boolean := false
    ) is

      -- Represent the expected error as a bus signal level.
      variable exp_e : std_logic;

    begin

      if EXP_ERR then exp_e := '1'; else exp_e := '0'; end if;

      adr_i <= ADDR;
      dat_i <= (others => '0');
      sel_i <= "1111";
      we_i  <= '0';
      cyc_i <= '1';
      stb_i <= '1';

      for k in 0 to 10 loop

        wait until rising_edge(clk_i);
        wait for 1 ns;
        exit when ack_o = '1' or err_o = '1';

      end loop;

      -- Check transfer status before interpreting returned data.
      a_wb_read_resp : assert (ack_o xor err_o) = '1' and err_o = exp_e
        report "WB read resp mismatch" severity failure;
      rval  := dat_o;
      wait until rising_edge(clk_i);
      cyc_i <= '0';
      stb_i <= '0';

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

        wait until rising_edge(clk_i);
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
    bus_write_sel(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), x"99887766", "0011", false);
    bus_read(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), rd_v, false);
    -- Check that unselected bytes retain their previous value.
    a_wb_partial_sel_i : assert rd_v = x"11227766"
      report "WB partial sel_i mismatch" severity failure;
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
    a_osvvm_wb_noc_coverage_incomplete : assert all_noc_bins_covered(cov)
      report "OSVVM WB NoC coverage incomplete" severity failure;
    report "Peripheral osvvm WB NoC PASS" severity note;
    done <= true;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
