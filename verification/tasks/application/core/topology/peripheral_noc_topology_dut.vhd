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
--              MPSoC-RISCV CPU                                               --
--              Network on Chip                                               --
--              AMBA4 AHB-Lite Bus Interface                                  --
--              Wishbone Bus Interface                                        --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2018-2019 by the author(s)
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
  use work.vhdl_pkg.all;

-- Expose a common lane interface for router and mesh configurations.

entity peripheral_noc_design is
  port (
    -- Clock and reset for the selected fabric and its flattened lane interface.
    clk       : in    std_logic;
    rst       : in    std_logic;
    network   : in    std_logic_vector(1 downto 0);
    in_flit   : in    std_logic_vector(1023 downto 0);
    in_last   : in    std_logic_vector(31 downto 0);
    in_valid  : in    std_logic_vector(31 downto 0);
    in_ready  : out   std_logic_vector(31 downto 0);
    out_flit  : out   std_logic_vector(1023 downto 0);
    out_last  : out   std_logic_vector(31 downto 0);
    out_valid : out   std_logic_vector(31 downto 0);
    out_ready : in    std_logic_vector(31 downto 0)
  );
end entity peripheral_noc_design;

-- Adapt packed test inputs and multiplex the selected fabric outputs.

architecture rtl of peripheral_noc_design is

  -- Collect each fabric's handshake and flit outputs before selecting a network.
  signal in_ready_network  : std_logic_matrix_t(0 to 3)(31 downto 0);
  signal out_flit_network  : std_logic_matrix_t(0 to 3)(1023 downto 0);
  signal out_last_network  : std_logic_matrix_t(0 to 3)(31 downto 0);
  signal out_valid_network : std_logic_matrix_t(0 to 3)(31 downto 0);

begin

  in_ready  <= in_ready_network(to_integer(unsigned(network)));
  out_flit  <= out_flit_network(to_integer(unsigned(network)));
  out_last  <= out_last_network(to_integer(unsigned(network)));
  out_valid <= out_valid_network(to_integer(unsigned(network)));

  -- Adapt the router network to the flattened fabric ports.

  blk_router_network : block

    -- Adapt the flat lane interface to per-node flits and handshakes.
    signal node_in_flit    : std_logic_3array_t(3 downto 0)(1 downto 0)(31 downto 0);
    signal node_in_last    : std_logic_matrix_t(3 downto 0)(1 downto 0);
    signal node_in_valid   : std_logic_matrix_t(3 downto 0)(1 downto 0);
    signal node_in_ready   : std_logic_matrix_t(3 downto 0)(1 downto 0);
    signal node_out_valid  : std_logic_matrix_t(3 downto 0)(1 downto 0);
    signal node_out_ready  : std_logic_matrix_t(3 downto 0)(1 downto 0);
    signal router_in_flit  : std_logic_matrix_t(3 downto 0)(31 downto 0);
    signal router_out_flit : std_logic_matrix_t(3 downto 0)(31 downto 0);
    signal router_in_last  : std_logic_vector(3 downto 0);
    signal router_out_last : std_logic_vector(3 downto 0);

  begin

    -- Connect the two channels belonging to each node.

    gen_node_ports : for node in 0 to 3 generate
      router_in_flit(node) <= node_in_flit(node)(1) when node_in_valid(node)(1) = '1' else node_in_flit(node)(0);
      router_in_last(node) <= node_in_last(node)(1) when node_in_valid(node)(1) = '1' else node_in_last(node)(0);

      -- Map each channel to its flat handshake and data lane.

      gen_channel_ports : for channel in 0 to 1 generate
        -- Interleave both virtual channels in the flat lane vector.
        constant LANE : integer := 2 * node + channel;

      begin
        node_in_flit(node)(channel)   <= in_flit(32 * LANE + 31 downto 32 * LANE);
        node_in_last(node)(channel)   <= in_last(LANE);
        node_in_valid(node)(channel)  <= in_valid(LANE) when unsigned(network) = 0 else '0';
        node_out_ready(node)(channel) <= out_ready(LANE);

        in_ready_network(0)(LANE)                            <= node_in_ready(node)(channel);
        out_valid_network(0)(LANE)                           <= node_out_valid(node)(channel);
        out_last_network(0)(LANE)                            <= router_out_last(node);
        out_flit_network(0)(32 * LANE + 31 downto 32 * LANE) <= router_out_flit(node);
      end generate gen_channel_ports;

    end generate gen_node_ports;

    in_ready_network(0)(31 downto 8)     <= (others => '0');
    out_flit_network(0)(1023 downto 256) <= (others => '0');
    out_last_network(0)(31 downto 8)     <= (others => '0');
    out_valid_network(0)(31 downto 8)    <= (others => '0');

    -- Exercise the router through this test interface.
    u_dut : entity work.peripheral_noc_router
      generic map (
        FLIT_WIDTH => 32,
        VCHANNELS  => 2,
        INPUTS     => 4,
        OUTPUTS    => 4,
        DESTS      => 4
      )
      port map (
        clk       => clk,
        rst       => rst,
        routes    => x"8421",
        in_flit   => router_in_flit,
        in_last   => router_in_last,
        in_valid  => node_in_valid,
        in_ready  => node_in_ready,
        out_flit  => router_out_flit,
        out_last  => router_out_last,
        out_valid => node_out_valid,
        out_ready => node_out_ready
      );

  end block blk_router_network;

  -- Adapt the mesh2d network to the flattened fabric ports.

  blk_mesh2d_network : block

    -- Adapt the flat lane interface to per-node flits and handshakes.
    signal node_in_flit   : std_logic_3array_t(3 downto 0)(1 downto 0)(31 downto 0);
    signal node_out_flit  : std_logic_3array_t(3 downto 0)(1 downto 0)(31 downto 0);
    signal node_in_last   : std_logic_matrix_t(3 downto 0)(1 downto 0);
    signal node_in_valid  : std_logic_matrix_t(3 downto 0)(1 downto 0);
    signal node_in_ready  : std_logic_matrix_t(3 downto 0)(1 downto 0);
    signal node_out_last  : std_logic_matrix_t(3 downto 0)(1 downto 0);
    signal node_out_valid : std_logic_matrix_t(3 downto 0)(1 downto 0);
    signal node_out_ready : std_logic_matrix_t(3 downto 0)(1 downto 0);

  begin

    -- Connect the two channels belonging to each node.

    gen_node_ports : for node in 0 to 3 generate
      -- Map each channel to its flat handshake and data lane.

      gen_channel_ports : for channel in 0 to 1 generate
        -- Interleave both virtual channels in the flat lane vector.
        constant LANE : integer := 2 * node + channel;

      begin
        node_in_flit(node)(channel)   <= in_flit(32 * LANE + 31 downto 32 * LANE);
        node_in_last(node)(channel)   <= in_last(LANE);
        node_in_valid(node)(channel)  <= in_valid(LANE) when unsigned(network) = 1 else '0';
        node_out_ready(node)(channel) <= out_ready(LANE);

        in_ready_network(1)(LANE)                            <= node_in_ready(node)(channel);
        out_valid_network(1)(LANE)                           <= node_out_valid(node)(channel);
        out_last_network(1)(LANE)                            <= node_out_last(node)(channel);
        out_flit_network(1)(32 * LANE + 31 downto 32 * LANE) <= node_out_flit(node)(channel);
      end generate gen_channel_ports;

    end generate gen_node_ports;

    in_ready_network(1)(31 downto 8)     <= (others => '0');
    out_flit_network(1)(1023 downto 256) <= (others => '0');
    out_last_network(1)(31 downto 8)     <= (others => '0');
    out_valid_network(1)(31 downto 8)    <= (others => '0');

    -- Exercise the mesh2d through this test interface.
    u_dut : entity work.peripheral_noc_mesh2d
      generic map (
        FLIT_WIDTH       => 32,
        CHANNELS         => 2,
        ENABLE_VCHANNELS => 1,
        X                => 2,
        Y                => 2,
        NODES            => 4
      )
      port map (
        clk       => clk,
        rst       => rst,
        in_flit   => node_in_flit,
        in_last   => node_in_last,
        in_valid  => node_in_valid,
        in_ready  => node_in_ready,
        out_flit  => node_out_flit,
        out_last  => node_out_last,
        out_valid => node_out_valid,
        out_ready => node_out_ready
      );

  end block blk_mesh2d_network;

  -- Adapt the mesh3d network to the flattened fabric ports.

  blk_mesh3d_network : block

    -- Adapt the flat lane interface to per-node flits and handshakes.
    signal node_in_flit   : std_logic_3array_t(7 downto 0)(1 downto 0)(31 downto 0);
    signal node_out_flit  : std_logic_3array_t(7 downto 0)(1 downto 0)(31 downto 0);
    signal node_in_last   : std_logic_matrix_t(7 downto 0)(1 downto 0);
    signal node_in_valid  : std_logic_matrix_t(7 downto 0)(1 downto 0);
    signal node_in_ready  : std_logic_matrix_t(7 downto 0)(1 downto 0);
    signal node_out_last  : std_logic_matrix_t(7 downto 0)(1 downto 0);
    signal node_out_valid : std_logic_matrix_t(7 downto 0)(1 downto 0);
    signal node_out_ready : std_logic_matrix_t(7 downto 0)(1 downto 0);

  begin

    -- Connect the two channels belonging to each node.

    gen_node_ports : for node in 0 to 7 generate
      -- Map each channel to its flat handshake and data lane.

      gen_channel_ports : for channel in 0 to 1 generate
        -- Interleave both virtual channels in the flat lane vector.
        constant LANE : integer := 2 * node + channel;

      begin
        node_in_flit(node)(channel)   <= in_flit(32 * LANE + 31 downto 32 * LANE);
        node_in_last(node)(channel)   <= in_last(LANE);
        node_in_valid(node)(channel)  <= in_valid(LANE) when unsigned(network) = 2 else '0';
        node_out_ready(node)(channel) <= out_ready(LANE);

        in_ready_network(2)(LANE)                            <= node_in_ready(node)(channel);
        out_valid_network(2)(LANE)                           <= node_out_valid(node)(channel);
        out_last_network(2)(LANE)                            <= node_out_last(node)(channel);
        out_flit_network(2)(32 * LANE + 31 downto 32 * LANE) <= node_out_flit(node)(channel);
      end generate gen_channel_ports;

    end generate gen_node_ports;

    in_ready_network(2)(31 downto 16)    <= (others => '0');
    out_flit_network(2)(1023 downto 512) <= (others => '0');
    out_last_network(2)(31 downto 16)    <= (others => '0');
    out_valid_network(2)(31 downto 16)   <= (others => '0');

    -- Exercise the mesh3d through this test interface.
    u_dut : entity work.peripheral_noc_mesh3d
      generic map (
        FLIT_WIDTH       => 32,
        CHANNELS         => 2,
        ENABLE_VCHANNELS => 1,
        X                => 2,
        Y                => 2,
        Z                => 2,
        NODES            => 8
      )
      port map (
        clk       => clk,
        rst       => rst,
        in_flit   => node_in_flit,
        in_last   => node_in_last,
        in_valid  => node_in_valid,
        in_ready  => node_in_ready,
        out_flit  => node_out_flit,
        out_last  => node_out_last,
        out_valid => node_out_valid,
        out_ready => node_out_ready
      );

  end block blk_mesh3d_network;

  -- Adapt the mesh4d network to the flattened fabric ports.

  blk_mesh4d_network : block
    -- Adapt the flat lane interface to per-node flits and handshakes.
    signal node_in_flit   : std_logic_3array_t(15 downto 0)(1 downto 0)(31 downto 0);
    signal node_out_flit  : std_logic_3array_t(15 downto 0)(1 downto 0)(31 downto 0);
    signal node_in_last   : std_logic_matrix_t(15 downto 0)(1 downto 0);
    signal node_in_valid  : std_logic_matrix_t(15 downto 0)(1 downto 0);
    signal node_in_ready  : std_logic_matrix_t(15 downto 0)(1 downto 0);
    signal node_out_last  : std_logic_matrix_t(15 downto 0)(1 downto 0);
    signal node_out_valid : std_logic_matrix_t(15 downto 0)(1 downto 0);
    signal node_out_ready : std_logic_matrix_t(15 downto 0)(1 downto 0);

  begin

    -- Connect the two channels belonging to each node.

    gen_node_ports : for node in 0 to 15 generate
      -- Map each channel to its flat handshake and data lane.

      gen_channel_ports : for channel in 0 to 1 generate
        -- Interleave both virtual channels in the flat lane vector.
        constant LANE : integer := 2 * node + channel;

      begin
        node_in_flit(node)(channel)   <= in_flit(32 * LANE + 31 downto 32 * LANE);
        node_in_last(node)(channel)   <= in_last(LANE);
        node_in_valid(node)(channel)  <= in_valid(LANE) when unsigned(network) = 3 else '0';
        node_out_ready(node)(channel) <= out_ready(LANE);

        in_ready_network(3)(LANE)                            <= node_in_ready(node)(channel);
        out_valid_network(3)(LANE)                           <= node_out_valid(node)(channel);
        out_last_network(3)(LANE)                            <= node_out_last(node)(channel);
        out_flit_network(3)(32 * LANE + 31 downto 32 * LANE) <= node_out_flit(node)(channel);
      end generate gen_channel_ports;

    end generate gen_node_ports;

    -- Exercise the mesh4d through this test interface.
    u_dut : entity work.peripheral_noc_mesh4d
      generic map (
        FLIT_WIDTH       => 32,
        CHANNELS         => 2,
        ENABLE_VCHANNELS => 1,
        X                => 2,
        Y                => 2,
        Z                => 2,
        T                => 2,
        NODES            => 16
      )
      port map (
        clk       => clk,
        rst       => rst,
        in_flit   => node_in_flit,
        in_last   => node_in_last,
        in_valid  => node_in_valid,
        in_ready  => node_in_ready,
        out_flit  => node_out_flit,
        out_last  => node_out_last,
        out_valid => node_out_valid,
        out_ready => node_out_ready
      );

  end block blk_mesh4d_network;

end architecture rtl;
