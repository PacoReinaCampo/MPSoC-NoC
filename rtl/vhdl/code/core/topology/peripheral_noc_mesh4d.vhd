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
--              Peripheral-NoC for MPSoC                                      --
--              Network on Chip for MPSoC                                     --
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
--   Stefan Wallentowitz <stefan@wallentowitz.de>
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;

-- Connect routers and terminate boundary ports in a 4D mesh.

entity peripheral_noc_mesh4d is
  generic (
    -- Configure the payload width in bits and the link geometry.
    FLIT_WIDTH : integer := 34;
    CHANNELS   : integer := 9;

    -- Choose whether channels share physical flit wires.
    ENABLE_VCHANNELS : integer := 1;

    -- Number of positions along the fourth axis.
    T : integer := 2;
    X : integer := 2;
    Y : integer := 2;
    Z : integer := 2;

    -- Input and output FIFO capacities are measured in flits.
    BUFFER_SIZE_IN  : integer := 4;
    BUFFER_SIZE_OUT : integer := 4;

    -- Flattened router count used for the tile interfaces.
    NODES : integer := 16
  );
  port (
    -- Clock and reset for this interface.
    clk : in    std_logic;
    rst : in    std_logic;

    -- Incoming flits and packet boundaries use the valid and ready handshake.
    in_flit  : in    std_logic_3array_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
    in_last  : in    std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
    in_valid : in    std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
    in_ready : out   std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);

    -- Outgoing payload and packet boundaries follow the selected route.
    out_flit  : out   std_logic_3array_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
    out_last  : out   std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
    out_valid : out   std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
    out_ready : in    std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)
  );
end entity peripheral_noc_mesh4d;

-- Wire the local router interfaces and select the next hop from destination coordinates.

architecture rtl of peripheral_noc_mesh4d is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_noc_vchannel_mux
    generic (
      -- Configure the payload width in bits and the link geometry.
      FLIT_WIDTH : integer := 32;
      CHANNELS   : integer := 9
    );
    port (
      -- Clock and reset for this interface.
      clk : in    std_logic;
      rst : in    std_logic;

      -- Incoming flits and packet boundaries use the valid and ready handshake.
      in_flit  : in    std_logic_matrix_t(CHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
      in_last  : in    std_logic_vector(CHANNELS - 1 downto 0);
      in_valid : in    std_logic_vector(CHANNELS - 1 downto 0);
      in_ready : out   std_logic_vector(CHANNELS - 1 downto 0);

      -- Outgoing payload and packet boundaries follow the selected route.
      out_flit  : out   std_logic_vector(FLIT_WIDTH - 1 downto 0);
      out_last  : out   std_logic;
      out_valid : out   std_logic_vector(CHANNELS - 1 downto 0);
      out_ready : in    std_logic_vector(CHANNELS - 1 downto 0)
    );
  end component;

  component peripheral_noc_router
    generic (
      -- Configure the payload width in bits and the link geometry.
      FLIT_WIDTH      : integer := 32;
      VCHANNELS       : integer := 9;
      INPUTS          : integer := 9;
      OUTPUTS         : integer := 9;
      BUFFER_SIZE_IN  : integer := 4;
      BUFFER_SIZE_OUT : integer := 4;
      DESTS           : integer := 8
    );
    port (
      -- Clock and reset for this interface.
      clk : in    std_logic;
      rst : in    std_logic;

      -- Each destination selects one slice of the output port mask table.
      routes : in    std_logic_vector(OUTPUTS * DESTS - 1 downto 0);

      -- Outgoing payload and packet boundaries follow the selected route.
      out_flit  : out   std_logic_matrix_t(OUTPUTS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
      out_last  : out   std_logic_vector(OUTPUTS - 1 downto 0);
      out_valid : out   std_logic_matrix_t(OUTPUTS - 1 downto 0)(VCHANNELS - 1 downto 0);
      out_ready : in    std_logic_matrix_t(OUTPUTS - 1 downto 0)(VCHANNELS - 1 downto 0);

      -- Incoming flits and packet boundaries use the valid and ready handshake.
      in_flit  : in    std_logic_matrix_t(INPUTS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
      in_last  : in    std_logic_vector(INPUTS - 1 downto 0);
      in_valid : in    std_logic_matrix_t(INPUTS - 1 downto 0)(VCHANNELS - 1 downto 0);
      in_ready : out   std_logic_matrix_t(INPUTS - 1 downto 0)(VCHANNELS - 1 downto 0)
    );
  end component;

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Commons
  -- Router channel and port dimensions.
  constant VCHANNELS : integer := 9;
  constant OUTPUTS   : integer := 9;
  constant INPUTS    : integer := 9;

  -- Those are indexes into the wiring arrays
  constant LOCAL : integer := 0;
  constant FWARD : integer := 1;
  constant UP    : integer := 2;
  constant NORTH : integer := 3;
  constant EAST  : integer := 4;
  constant BWARD : integer := 5;
  constant DOWN  : integer := 6;
  constant SOUTH : integer := 7;
  constant WEST  : integer := 8;

  -- Those are direction codings that match the wiring indices
  -- above. The router is configured to use those to select the
  -- proper output port.
  constant DIR_LOCAL : std_logic_vector(8 downto 0) := "000000001";
  constant DIR_FWARD : std_logic_vector(8 downto 0) := "000000010";
  constant DIR_UP    : std_logic_vector(8 downto 0) := "000000100";
  constant DIR_NORTH : std_logic_vector(8 downto 0) := "000001000";
  constant DIR_EAST  : std_logic_vector(8 downto 0) := "000010000";
  constant DIR_BWARD : std_logic_vector(8 downto 0) := "000100000";
  constant DIR_DOWN  : std_logic_vector(8 downto 0) := "001000000";
  constant DIR_SOUTH : std_logic_vector(8 downto 0) := "010000000";
  constant DIR_WEST  : std_logic_vector(8 downto 0) := "100000000";

  -- Number of physical channels between routers. This is essentially
  -- the number of flits (and last) between the routers.
  constant PCHANNELS : integer := ternary(1, CHANNELS, ENABLE_VCHANNELS);

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  -- Arrays of wires between the routers. Each router has a
  -- pair of NoC wires per direction and below those are hooked
  -- up.
  -- Incoming links indexed by tile, port and channel.
  signal node_in_flit  : std_logic_4array_t(NODES - 1 downto 0)(OUTPUTS - 1 downto 0)(PCHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
  signal node_in_last  : std_logic_3array_t(NODES - 1 downto 0)(OUTPUTS - 1 downto 0)(PCHANNELS - 1 downto 0);
  signal node_in_valid : std_logic_3array_t(NODES - 1 downto 0)(OUTPUTS - 1 downto 0)(CHANNELS - 1 downto 0);
  signal node_in_ready : std_logic_3array_t(NODES - 1 downto 0)(OUTPUTS - 1 downto 0)(CHANNELS - 1 downto 0);

  -- Outgoing links indexed by tile, port and channel.
  signal node_out_flit  : std_logic_4array_t(NODES - 1 downto 0)(OUTPUTS - 1 downto 0)(PCHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
  signal node_out_last  : std_logic_3array_t(NODES - 1 downto 0)(OUTPUTS - 1 downto 0)(PCHANNELS - 1 downto 0);
  signal node_out_valid : std_logic_3array_t(NODES - 1 downto 0)(OUTPUTS - 1 downto 0)(CHANNELS - 1 downto 0);
  signal node_out_ready : std_logic_3array_t(NODES - 1 downto 0)(OUTPUTS - 1 downto 0)(CHANNELS - 1 downto 0);

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------

  -- Get the node number

  function node_num (
    -- Router coordinates in mesh order.
    xd : integer;
    yd : integer;
    zd : integer;
    td : integer
  ) return integer is
  begin

    return xd + yd * X + zd * X * Y + td * X * Y * Z;

  end function node_num;

  -- Get the node forward of position

  function fward_of (
    -- Router coordinates in mesh order.
    xd : integer;
    yd : integer;
    zd : integer;
    td : integer
  ) return integer is
  begin

    return xd + yd * X + zd * X * Y + (td + 1) * X * Y * Z;

  end function fward_of;

  -- Get the node up of position

  function up_of (
    -- Router coordinates in mesh order.
    xd : integer;
    yd : integer;
    zd : integer;
    td : integer
  ) return integer is
  begin

    return xd + yd * X + (zd + 1) * X * Y + td * X * Y * Z;

  end function up_of;

  -- Get the node north of position

  function north_of (
    -- Router coordinates in mesh order.
    xd : integer;
    yd : integer;
    zd : integer;
    td : integer
  ) return integer is
  begin

    return xd + (yd + 1) * X + zd * X * Y + td * X * Y * Z;

  end function north_of;

  -- Get the node east of position

  function east_of (
    -- Router coordinates in mesh order.
    xd : integer;
    yd : integer;
    zd : integer;
    td : integer
  ) return integer is
  begin

    return (xd + 1) + yd * X + zd * X * Y + td * X * Y * Z;

  end function east_of;

  -- Get the node backward of position

  function bward_of (
    -- Router coordinates in mesh order.
    xd : integer;
    yd : integer;
    zd : integer;
    td : integer
  ) return integer is
  begin

    return xd + yd * X + zd * X * Y + (td - 1) * X * Y * Z;

  end function bward_of;

  -- Get the node down of position

  function down_of (
    -- Router coordinates in mesh order.
    xd : integer;
    yd : integer;
    zd : integer;
    td : integer
  ) return integer is
  begin

    return xd + yd * X + (zd - 1) * X * Y + td * X * Y * Z;

  end function down_of;

  -- Get the node south of position

  function south_of (
    -- Router coordinates in mesh order.
    xd : integer;
    yd : integer;
    zd : integer;
    td : integer
  ) return integer is
  begin

    return xd + (yd - 1) * X + zd * X * Y + td * X * Y * Z;

  end function south_of;

  -- Get the node west of position

  function west_of (
    -- Router coordinates in mesh order.
    xd : integer;
    yd : integer;
    zd : integer;
    td : integer
  ) return integer is
  begin

    return (xd - 1) + yd * X + zd * X * Y + td * X * Y * Z;

  end function west_of;

  -- Build one output mask per destination for this source coordinate.

  function gen_routes (
    -- Source coordinates used for the routing table.
    source_x : integer;
    source_y : integer;
    source_z : integer;
    source_t : integer
  ) return std_logic_vector is

    -- Flattened destination index and output direction.
    variable nd                : integer;
    variable d                 : std_logic_vector(OUTPUTS - 1 downto 0);
    variable gen_routes_result : std_logic_vector(NODES * 9 - 1 downto 0);

  begin

    gen_routes_result := (others => '0');

    for td in 0 to T - 1 loop

      for zd in 0 to Z - 1 loop

        for yd in 0 to Y - 1 loop

          for xd in 0 to X - 1 loop

            nd := node_num(xd, yd, zd, td);

            if xd /= source_x then
              if xd < source_x then
                d := DIR_WEST;
              else
                d := DIR_EAST;
              end if;
            elsif yd /= source_y then
              if yd < source_y then
                d := DIR_SOUTH;
              else
                d := DIR_NORTH;
              end if;
            elsif zd /= source_z then
              if zd < source_z then
                d := DIR_DOWN;
              else
                d := DIR_UP;
              end if;
            elsif td /= source_t then
              if td < source_t then
                d := DIR_BWARD;
              else
                d := DIR_FWARD;
              end if;
            else
              d := DIR_LOCAL;
            end if;

            gen_routes_result(OUTPUTS * (nd + 1) - 1 downto OUTPUTS * nd) := d;

          end loop;

        end loop;

      end loop;

    end loop;

    return gen_routes_result;

  end gen_routes;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- With virtual channels, we generate one router per node and
  -- then add a virtual channel muxer between the tiles and the
  -- local router input. On the output the "demux" is plain
  -- wiring.

  -- Replicate the remaining topology along the T axis.

  gen_t_coordinate : for td in 0 to T - 1 generate
    -- Replicate the remaining topology along the Z axis.

    gen_z_coordinate : for zd in 0 to Z - 1 generate
      -- Replicate the remaining topology along the Y axis.

      gen_y_coordinate : for yd in 0 to Y - 1 generate
        -- Replicate the remaining topology along the X axis.

        gen_x_coordinate : for xd in 0 to X - 1 generate
          -- Choose between shared and independent physical channels.

          gen_channel_mode : if gen_channel_mode_enabled : (ENABLE_VCHANNELS = 1) generate
            -- Channel-local data and handshake connections to the router.
            signal phys_in_flit  : std_logic_matrix_t(INPUTS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
            signal phys_in_last  : std_logic_vector(INPUTS - 1 downto 0);
            signal phys_out_flit : std_logic_matrix_t(OUTPUTS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
            signal phys_out_last : std_logic_vector(OUTPUTS - 1 downto 0);

          begin
            -- Mux inputs to virtual channels
            u_vchannel_mux : peripheral_noc_vchannel_mux
              generic map (
                FLIT_WIDTH => FLIT_WIDTH,
                CHANNELS   => CHANNELS
              )
              port map (
                clk => clk,
                rst => rst,

                in_flit  => in_flit (node_num(xd, yd, zd, td)),
                in_last  => in_last (node_num(xd, yd, zd, td)),
                in_valid => in_valid (node_num(xd, yd, zd, td)),
                in_ready => in_ready (node_num(xd, yd, zd, td)),

                out_flit  => node_in_flit (node_num(xd, yd, zd, td))(LOCAL)(0),
                out_last  => node_in_last (node_num(xd, yd, zd, td))(LOCAL)(0),
                out_valid => node_in_valid (node_num(xd, yd, zd, td))(LOCAL),
                out_ready => node_in_ready (node_num(xd, yd, zd, td))(LOCAL)
              );

            -- Replicate the flit to all output channels and the
            -- rest is just wiring

            gen_broadcast_flit : for c in 0 to CHANNELS - 1 generate
              out_flit(node_num(xd, yd, zd, td))(c) <= node_out_flit(node_num(xd, yd, zd, td))(LOCAL)(0);
              out_last(node_num(xd, yd, zd, td))(c) <= node_out_last(node_num(xd, yd, zd, td))(LOCAL)(0);
            end generate gen_broadcast_flit;

            out_valid(node_num(xd, yd, zd, td)) <= node_out_valid(node_num(xd, yd, zd, td))(LOCAL);

            node_out_ready(node_num(xd, yd, zd, td))(LOCAL) <= out_ready(node_num(xd, yd, zd, td));

            -- Connect the shared flit and per-channel handshake for each router port.

            gen_router_port : for p in 0 to OUTPUTS - 1 generate
              phys_in_flit(p)                               <= node_in_flit(node_num(xd, yd, zd, td))(p)(0);
              phys_in_last(p)                               <= node_in_last(node_num(xd, yd, zd, td))(p)(0);
              node_out_flit(node_num(xd, yd, zd, td))(p)(0) <= phys_out_flit(p);
              node_out_last(node_num(xd, yd, zd, td))(p)(0) <= phys_out_last(p);
            end generate gen_router_port;

            -- Instantiate the router. We call a function to
            -- generate the routing table
            u_router : peripheral_noc_router
              generic map (
                FLIT_WIDTH      => FLIT_WIDTH,
                VCHANNELS       => CHANNELS,
                INPUTS          => 9,
                OUTPUTS         => 9,
                BUFFER_SIZE_IN  => BUFFER_SIZE_IN,
                BUFFER_SIZE_OUT => BUFFER_SIZE_OUT,
                DESTS           => NODES
              )
              port map (
                clk => clk,
                rst => rst,

                routes => gen_routes(xd, yd, zd, td),

                in_flit  => phys_in_flit,
                in_last  => phys_in_last,
                in_valid => node_in_valid (node_num(xd, yd, zd, td)),
                in_ready => node_in_ready (node_num(xd, yd, zd, td)),

                out_flit  => phys_out_flit,
                out_last  => phys_out_last,
                out_valid => node_out_valid (node_num(xd, yd, zd, td)),
                out_ready => node_out_ready (node_num(xd, yd, zd, td))
              );

          else gen_channel_mode_fallback : generate
            out_flit (node_num(xd, yd, zd, td))  <= node_out_flit (node_num(xd, yd, zd, td))(LOCAL);
            out_last (node_num(xd, yd, zd, td))  <= node_out_last (node_num(xd, yd, zd, td))(LOCAL);
            out_valid (node_num(xd, yd, zd, td)) <= node_out_valid (node_num(xd, yd, zd, td))(LOCAL);

            node_out_ready(node_num(xd, yd, zd, td))(LOCAL) <= out_ready(node_num(xd, yd, zd, td));

            node_in_flit (node_num(xd, yd, zd, td))(LOCAL)  <= in_flit (node_num(xd, yd, zd, td));
            node_in_last (node_num(xd, yd, zd, td))(LOCAL)  <= in_last (node_num(xd, yd, zd, td));
            node_in_valid (node_num(xd, yd, zd, td))(LOCAL) <= in_valid (node_num(xd, yd, zd, td));

            in_ready(node_num(xd, yd, zd, td)) <= node_in_ready(node_num(xd, yd, zd, td))(LOCAL);

            -- Allocate a separate physical data path for each channel.

            gen_physical_channel : for c in 0 to CHANNELS - 1 generate
              -- Channel-local data and handshake connections to the router.
              signal phys_in_flit   : std_logic_matrix_t(INPUTS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
              signal phys_in_last   : std_logic_vector(INPUTS - 1 downto 0);
              signal phys_in_valid  : std_logic_matrix_t(INPUTS - 1 downto 0)(0 downto 0);
              signal phys_in_ready  : std_logic_matrix_t(INPUTS - 1 downto 0)(0 downto 0);
              signal phys_out_flit  : std_logic_matrix_t(OUTPUTS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
              signal phys_out_last  : std_logic_vector(OUTPUTS - 1 downto 0);
              signal phys_out_valid : std_logic_matrix_t(OUTPUTS - 1 downto 0)(0 downto 0);
              signal phys_out_ready : std_logic_matrix_t(OUTPUTS - 1 downto 0)(0 downto 0);

            begin

              -- Re-wire the ports

              gen_physical_port : for p in 0 to OUTPUTS - 1 generate
                phys_in_flit(p)     <= node_in_flit (node_num(xd, yd, zd, td))(p)(c);
                phys_in_last(p)     <= node_in_last (node_num(xd, yd, zd, td))(p)(c);
                phys_in_valid(p)(0) <= node_in_valid (node_num(xd, yd, zd, td))(p)(c);

                node_in_ready (node_num(xd, yd, zd, td))(p)(c) <= phys_in_ready(p)(0);

                node_out_flit (node_num(xd, yd, zd, td))(p)(c)  <= phys_out_flit(p);
                node_out_last (node_num(xd, yd, zd, td))(p)(c)  <= phys_out_last(p);
                node_out_valid (node_num(xd, yd, zd, td))(p)(c) <= phys_out_valid(p)(0);

                phys_out_ready(p)(0) <= node_out_ready (node_num(xd, yd, zd, td))(p)(c);
              end generate gen_physical_port;

              -- Instantiate the router. We call a function to
              -- generate the routing table
              u_router : peripheral_noc_router
                generic map (
                  FLIT_WIDTH      => FLIT_WIDTH,
                  VCHANNELS       => 1,
                  INPUTS          => 9,
                  OUTPUTS         => 9,
                  BUFFER_SIZE_IN  => BUFFER_SIZE_IN,
                  BUFFER_SIZE_OUT => BUFFER_SIZE_OUT,
                  DESTS           => NODES
                )
                port map (
                  clk => clk,
                  rst => rst,

                  routes => gen_routes(xd, yd, zd, td),

                  in_flit  => phys_in_flit,
                  in_last  => phys_in_last,
                  in_valid => phys_in_valid,
                  in_ready => phys_in_ready,

                  out_flit  => phys_out_flit,
                  out_last  => phys_out_last,
                  out_valid => phys_out_valid,
                  out_ready => phys_out_ready
                );

            end generate gen_physical_channel;

          end generate gen_channel_mode;

          -- The following are all the connections of the routers
          -- in the four directions. If the router is on an outer
          -- border, tie off.

          gen_backward_link : if gen_backward_link_enabled : (td > 0) generate
            node_in_flit (node_num(xd, yd, zd, td))(BWARD)   <= node_out_flit (bward_of(xd, yd, zd, td))(FWARD);
            node_in_last (node_num(xd, yd, zd, td))(BWARD)   <= node_out_last (bward_of(xd, yd, zd, td))(FWARD);
            node_in_valid (node_num(xd, yd, zd, td))(BWARD)  <= node_out_valid (bward_of(xd, yd, zd, td))(FWARD);
            node_out_ready (node_num(xd, yd, zd, td))(BWARD) <= node_in_ready (bward_of(xd, yd, zd, td))(FWARD);
          elsif gen_backward_link_fallback : (td <= 0) generate
            node_in_flit (node_num(xd, yd, zd, td))(BWARD)   <= (others => (others => 'X'));
            node_in_last (node_num(xd, yd, zd, td))(BWARD)   <= (others => 'X');
            node_in_valid (node_num(xd, yd, zd, td))(BWARD)  <= (others => '0');
            node_out_ready (node_num(xd, yd, zd, td))(BWARD) <= (others => '0');
          end generate gen_backward_link;

          -- Connect the forward neighbor where present and terminate the mesh boundary otherwise.

          gen_forward_link : if gen_forward_link_enabled : (td < T - 1) generate
            node_in_flit (node_num(xd, yd, zd, td))(FWARD)   <= node_out_flit (fward_of(xd, yd, zd, td))(BWARD);
            node_in_last (node_num(xd, yd, zd, td))(FWARD)   <= node_out_last (fward_of(xd, yd, zd, td))(BWARD);
            node_in_valid (node_num(xd, yd, zd, td))(FWARD)  <= node_out_valid (fward_of(xd, yd, zd, td))(BWARD);
            node_out_ready (node_num(xd, yd, zd, td))(FWARD) <= node_in_ready (fward_of(xd, yd, zd, td))(BWARD);
          elsif gen_forward_link_fallback : (td >= T - 1) generate
            node_in_flit (node_num(xd, yd, zd, td))(FWARD)   <= (others => (others => 'X'));
            node_in_last (node_num(xd, yd, zd, td))(FWARD)   <= (others => 'X');
            node_in_valid (node_num(xd, yd, zd, td))(FWARD)  <= (others => '0');
            node_out_ready (node_num(xd, yd, zd, td))(FWARD) <= (others => '0');
          end generate gen_forward_link;

          -- Connect the down neighbor where present and terminate the mesh boundary otherwise.

          gen_down_link : if gen_down_link_enabled : (zd > 0) generate
            node_in_flit (node_num(xd, yd, zd, td))(DOWN)   <= node_out_flit (down_of(xd, yd, zd, td))(UP);
            node_in_last (node_num(xd, yd, zd, td))(DOWN)   <= node_out_last (down_of(xd, yd, zd, td))(UP);
            node_in_valid (node_num(xd, yd, zd, td))(DOWN)  <= node_out_valid (down_of(xd, yd, zd, td))(UP);
            node_out_ready (node_num(xd, yd, zd, td))(DOWN) <= node_in_ready (down_of(xd, yd, zd, td))(UP);
          elsif gen_down_link_fallback : (zd <= 0) generate
            node_in_flit (node_num(xd, yd, zd, td))(DOWN)   <= (others => (others => 'X'));
            node_in_last (node_num(xd, yd, zd, td))(DOWN)   <= (others => 'X');
            node_in_valid (node_num(xd, yd, zd, td))(DOWN)  <= (others => '0');
            node_out_ready (node_num(xd, yd, zd, td))(DOWN) <= (others => '0');
          end generate gen_down_link;

          -- Connect the up neighbor where present and terminate the mesh boundary otherwise.

          gen_up_link : if gen_up_link_enabled : (zd < Z - 1) generate
            node_in_flit (node_num(xd, yd, zd, td))(UP)   <= node_out_flit (up_of(xd, yd, zd, td))(DOWN);
            node_in_last (node_num(xd, yd, zd, td))(UP)   <= node_out_last (up_of(xd, yd, zd, td))(DOWN);
            node_in_valid (node_num(xd, yd, zd, td))(UP)  <= node_out_valid (up_of(xd, yd, zd, td))(DOWN);
            node_out_ready (node_num(xd, yd, zd, td))(UP) <= node_in_ready (up_of(xd, yd, zd, td))(DOWN);
          elsif gen_up_link_fallback : (zd >= Z - 1) generate
            node_in_flit (node_num(xd, yd, zd, td))(UP)   <= (others => (others => 'X'));
            node_in_last (node_num(xd, yd, zd, td))(UP)   <= (others => 'X');
            node_in_valid (node_num(xd, yd, zd, td))(UP)  <= (others => '0');
            node_out_ready (node_num(xd, yd, zd, td))(UP) <= (others => '0');
          end generate gen_up_link;

          -- Connect the south neighbor where present and terminate the mesh boundary otherwise.

          gen_south_link : if gen_south_link_enabled : (yd > 0) generate
            node_in_flit (node_num(xd, yd, zd, td))(SOUTH)   <= node_out_flit (south_of(xd, yd, zd, td))(NORTH);
            node_in_last (node_num(xd, yd, zd, td))(SOUTH)   <= node_out_last (south_of(xd, yd, zd, td))(NORTH);
            node_in_valid (node_num(xd, yd, zd, td))(SOUTH)  <= node_out_valid (south_of(xd, yd, zd, td))(NORTH);
            node_out_ready (node_num(xd, yd, zd, td))(SOUTH) <= node_in_ready (south_of(xd, yd, zd, td))(NORTH);
          elsif gen_south_link_fallback : (yd <= 0) generate
            node_in_flit (node_num(xd, yd, zd, td))(SOUTH)   <= (others => (others => 'X'));
            node_in_last (node_num(xd, yd, zd, td))(SOUTH)   <= (others => 'X');
            node_in_valid (node_num(xd, yd, zd, td))(SOUTH)  <= (others => '0');
            node_out_ready (node_num(xd, yd, zd, td))(SOUTH) <= (others => '0');
          end generate gen_south_link;

          -- Connect the north neighbor where present and terminate the mesh boundary otherwise.

          gen_north_link : if gen_north_link_enabled : (yd < Y - 1) generate
            node_in_flit (node_num(xd, yd, zd, td))(NORTH)   <= node_out_flit (north_of(xd, yd, zd, td))(SOUTH);
            node_in_last (node_num(xd, yd, zd, td))(NORTH)   <= node_out_last (north_of(xd, yd, zd, td))(SOUTH);
            node_in_valid (node_num(xd, yd, zd, td))(NORTH)  <= node_out_valid (north_of(xd, yd, zd, td))(SOUTH);
            node_out_ready (node_num(xd, yd, zd, td))(NORTH) <= node_in_ready (north_of(xd, yd, zd, td))(SOUTH);
          elsif gen_north_link_fallback : (yd >= Y - 1) generate
            node_in_flit (node_num(xd, yd, zd, td))(NORTH)   <= (others => (others => 'X'));
            node_in_last (node_num(xd, yd, zd, td))(NORTH)   <= (others => 'X');
            node_in_valid (node_num(xd, yd, zd, td))(NORTH)  <= (others => '0');
            node_out_ready (node_num(xd, yd, zd, td))(NORTH) <= (others => '0');
          end generate gen_north_link;

          -- Connect the west neighbor where present and terminate the mesh boundary otherwise.

          gen_west_link : if gen_west_link_enabled : (xd > 0) generate
            node_in_flit (node_num(xd, yd, zd, td))(WEST)   <= node_out_flit (west_of(xd, yd, zd, td))(EAST);
            node_in_last (node_num(xd, yd, zd, td))(WEST)   <= node_out_last (west_of(xd, yd, zd, td))(EAST);
            node_in_valid (node_num(xd, yd, zd, td))(WEST)  <= node_out_valid (west_of(xd, yd, zd, td))(EAST);
            node_out_ready (node_num(xd, yd, zd, td))(WEST) <= node_in_ready (west_of(xd, yd, zd, td))(EAST);
          elsif gen_west_link_fallback : (xd <= 0) generate
            node_in_flit (node_num(xd, yd, zd, td))(WEST)   <= (others => (others => 'X'));
            node_in_last (node_num(xd, yd, zd, td))(WEST)   <= (others => 'X');
            node_in_valid (node_num(xd, yd, zd, td))(WEST)  <= (others => '0');
            node_out_ready (node_num(xd, yd, zd, td))(WEST) <= (others => '0');
          end generate gen_west_link;

          -- Connect the east neighbor where present and terminate the mesh boundary otherwise.

          gen_east_link : if gen_east_link_enabled : (xd < X - 1) generate
            node_in_flit (node_num(xd, yd, zd, td))(EAST)   <= node_out_flit (east_of(xd, yd, zd, td))(WEST);
            node_in_last (node_num(xd, yd, zd, td))(EAST)   <= node_out_last (east_of(xd, yd, zd, td))(WEST);
            node_in_valid (node_num(xd, yd, zd, td))(EAST)  <= node_out_valid (east_of(xd, yd, zd, td))(WEST);
            node_out_ready (node_num(xd, yd, zd, td))(EAST) <= node_in_ready (east_of(xd, yd, zd, td))(WEST);
          elsif gen_east_link_fallback : (xd >= X - 1) generate
            node_in_flit (node_num(xd, yd, zd, td))(EAST)   <= (others => (others => 'X'));
            node_in_last (node_num(xd, yd, zd, td))(EAST)   <= (others => 'X');
            node_in_valid (node_num(xd, yd, zd, td))(EAST)  <= (others => '0');
            node_out_ready (node_num(xd, yd, zd, td))(EAST) <= (others => '0');
          end generate gen_east_link;

        end generate gen_x_coordinate;

      end generate gen_y_coordinate;

    end generate gen_z_coordinate;

  end generate gen_t_coordinate;

end architecture rtl;
