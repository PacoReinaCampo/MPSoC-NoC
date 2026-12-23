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
--              TileLink TL-UL Bus Interface                                  --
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
  use work.peripheral_tl_pkg.all;
  use work.peripheral_osvvm_design_pkg.all;
  use work.peripheral_osvvm_model_pkg.all;

-- Exercise the TileLink interface to the NoC peripheral.

entity peripheral_osvvm_tb is
end entity peripheral_osvvm_tb;

-- Coordinate stimulus, response checks and simulation completion.

architecture test of peripheral_osvvm_tb is

  -- Base of the peripheral register space used for this test.
  constant BASE_ADDR : std_logic_vector(31 downto 0) := x"00000000";

  -- TileLink clock, active-high reset and request controls.
  signal clk       : std_logic                     := '0';
  signal rst       : std_logic                     := '1';
  signal irq       : std_logic;
  signal a_valid   : std_logic                     := '0';
  signal a_ready   : std_logic;
  signal a_opcode  : std_logic_vector(2 downto 0)  := (others => '0');
  signal a_param   : std_logic_vector(2 downto 0)  := (others => '0');
  signal a_size    : std_logic_vector(2 downto 0)  := "010";
  signal a_source  : std_logic_vector(3 downto 0)  := (others => '0');
  signal a_address : std_logic_vector(31 downto 0) := (others => '0');
  signal a_mask    : std_logic_vector(3 downto 0)  := "1111";
  signal a_data    : std_logic_vector(31 downto 0) := (others => '0');
  signal a_corrupt : std_logic                     := '0';
  signal d_valid   : std_logic;
  signal d_ready   : std_logic                     := '0';
  signal d_opcode  : std_logic_vector(2 downto 0);
  signal d_param   : std_logic_vector(1 downto 0);
  signal d_size    : std_logic_vector(2 downto 0);
  signal d_source  : std_logic_vector(3 downto 0);
  signal d_sink    : std_logic;
  signal d_denied  : std_logic;
  signal d_data    : std_logic_vector(31 downto 0);
  signal d_corrupt : std_logic;
  signal done      : boolean                       := false;

begin

  clk <= not clk after 5 ns when not done else '0';

  -- Connect the TileLink device under test.
  u_dut : entity work.peripheral_osvvm_design
    generic map (
      DIMENSIONS => 2,
      MESH_X     => 2,
      MESH_Y     => 2,
      BASE_ADDR  => BASE_ADDR
    )
    port map (
      clk       => clk,
      rst       => rst,
      irq       => irq,
      a_valid   => a_valid,
      a_ready   => a_ready,
      a_opcode  => a_opcode,
      a_param   => a_param,
      a_size    => a_size,
      a_source  => a_source,
      a_address => a_address,
      a_mask    => a_mask,
      a_data    => a_data,
      a_corrupt => a_corrupt,
      d_valid   => d_valid,
      d_ready   => d_ready,
      d_opcode  => d_opcode,
      d_param   => d_param,
      d_size    => d_size,
      d_source  => d_source,
      d_sink    => d_sink,
      d_denied  => d_denied,
      d_data    => d_data,
      d_corrupt => d_corrupt
    );

  -- Reset the interface and exercise TileLink register access and packet delivery.
  p_stimulus : process

    -- Accumulate functional coverage across the directed tests.
    variable cov  : CovBinType(0 to 5) := (others => ONE_BIN(ONE_BIN'low));
    variable rd_v : std_logic_vector(31 downto 0);

    -- Assert reset and initialize the bus controls before issuing requests.

    procedure reset_bus is
    begin

      rst     <= '1';
      a_valid <= '0';
      d_ready <= '0';
      wait for 1 ns;
      -- Verify the idle bus response and inactive interrupt after reset.
      a_tl_reset_state : assert d_valid = '0' and a_ready = '0' and irq = '0'
        report "TL reset state failed" severity failure;
      wait until rising_edge(clk);
      wait until rising_edge(clk);
      rst <= '0';
      wait until rising_edge(clk);

    end procedure reset_bus;

    -- Apply the byte mask when updating a register.

    procedure bus_write_mask (
      -- Transfer address and associated request or response fields.
      constant ADDR    : in std_logic_vector(31 downto 0);
      constant DATA    : in std_logic_vector(31 downto 0);
      constant MASK    : in std_logic_vector(3 downto 0);
      constant OPCODE  : in std_logic_vector(2 downto 0);
      constant EXP_ERR : in boolean
    ) is

      -- Convert the expected error to a channel D denial bit.
      variable exp_den : std_logic;

    begin

      if EXP_ERR then exp_den := '1'; else exp_den := '0'; end if;

      a_valid   <= '1';
      a_opcode  <= OPCODE;
      a_param   <= "000";
      a_size    <= "010";
      a_source  <= x"3";
      a_address <= ADDR;
      a_mask    <= MASK;
      a_data    <= DATA;
      a_corrupt <= '0';
      d_ready   <= '0';
      wait for 1 ns;
      -- Require acceptance on channel A.
      a_tl_write_a_ready : assert a_ready = '1'
        report "TL write a_ready failed" severity failure;
      wait until rising_edge(clk);
      a_valid <= '0';
      wait for 1 ns;
      -- Verify the channel D acknowledgment, source and status.
      a_tl_write_d_channel : assert d_valid = '1' and d_opcode = OPCODE_TL_D_ACCESS_ACK and d_source = x"3" and
             d_denied = exp_den and d_corrupt = '0'
        report "TL write D channel mismatch" severity failure;
      d_ready <= '1';
      wait until rising_edge(clk);
      d_ready <= '0';

    end procedure bus_write_mask;

    -- Issue a TileLink write and verify completion status.

    procedure bus_write (
      -- Transfer address and associated request or response fields.
      constant ADDR    : in std_logic_vector(31 downto 0);
      constant DATA    : in std_logic_vector(31 downto 0);
      constant EXP_ERR : in boolean := false
    ) is
    begin

      bus_write_mask(ADDR, DATA, "1111", OPCODE_TL_A_PUT_FULL_DATA, EXP_ERR);

    end procedure bus_write;

    -- Issue a TileLink read and check the returned response.

    procedure bus_read (
      -- Transfer address and associated request or response fields.
      constant ADDR : in  std_logic_vector(31 downto 0);
      -- Return the value read from the addressed register.
      variable rval : out std_logic_vector(31 downto 0);
      -- Expected error indication for the requested transfer.
      constant EXP_ERR : in  boolean := false
    ) is

      -- Convert the expected error to a channel D denial bit.
      variable exp_den : std_logic;

    begin

      if EXP_ERR then exp_den := '1'; else exp_den := '0'; end if;

      a_valid   <= '1';
      a_opcode  <= OPCODE_TL_A_GET;
      a_param   <= "000";
      a_size    <= "010";
      a_source  <= x"6";
      a_address <= ADDR;
      a_mask    <= "1111";
      a_data    <= (others => '0');
      a_corrupt <= '0';
      d_ready   <= '0';
      wait for 1 ns;
      -- Require acceptance on channel A.
      a_tl_read_a_ready : assert a_ready = '1'
        report "TL read a_ready failed" severity failure;
      wait until rising_edge(clk);
      a_valid <= '0';
      wait for 1 ns;
      -- Verify the channel D acknowledgment, source and status.
      a_tl_read_d_channel : assert d_valid = '1' and d_opcode = OPCODE_TL_D_ACCESS_ACK_DATA and d_source = x"6" and
             d_denied = exp_den and d_corrupt = exp_den
        report "TL read D channel mismatch" severity failure;
      rval    := d_data;
      d_ready <= '1';
      wait until rising_edge(clk);
      d_ready <= '0';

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

        wait until rising_edge(clk);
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
    bus_write_mask(noc_tile_addr(BASE_ADDR,
                                 0, REG_TX_DATA), x"55667788", "1010", OPCODE_TL_A_PUT_PARTIAL_DATA, false);
    bus_read(noc_tile_addr(BASE_ADDR, 0, REG_TX_DATA), rd_v, false);
    -- Apply only the enabled TileLink byte lanes.
    a_tl_putpartialdata : assert rd_v = x"55227744"
      report "TL PutPartialData mismatch" severity failure;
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
    a_osvvm_tl_noc_coverage_incomplete : assert all_noc_bins_covered(cov)
      report "OSVVM TL NoC coverage incomplete" severity failure;
    report "Peripheral osvvm TL NoC PASS" severity note;
    done <= true;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
