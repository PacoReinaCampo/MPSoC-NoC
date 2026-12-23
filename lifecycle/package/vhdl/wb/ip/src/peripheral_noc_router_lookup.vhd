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

-- Decode the header destination and retain its route through the packet.

entity peripheral_noc_router_lookup is
  generic (
    -- Configure the payload width in bits and the link geometry.
    FLIT_WIDTH : integer := 32;
    DEST_WIDTH : integer := 5;
    DESTS      : integer := 1;
    OUTPUTS    : integer := 1
  );
  port (
    -- Clock and reset for this interface.
    clk : in    std_logic;
    rst : in    std_logic;

    -- Each destination selects one slice of the output port mask table.
    routes : in    std_logic_vector(DESTS * OUTPUTS - 1 downto 0);

    -- Incoming flits and packet boundaries use the valid and ready handshake.
    in_flit  : in    std_logic_vector(FLIT_WIDTH - 1 downto 0);
    in_last  : in    std_logic;
    in_valid : in    std_logic;
    in_ready : out   std_logic;

    -- Downstream validity and acceptance are tracked per channel.
    out_valid : out   std_logic_vector(OUTPUTS - 1 downto 0);
    out_last  : out   std_logic;
    out_flit  : out   std_logic_vector(FLIT_WIDTH - 1 downto 0);
    out_ready : in    std_logic_vector(OUTPUTS - 1 downto 0)
  );
end entity peripheral_noc_router_lookup;

-- Decode the header destination and retain its route through the packet.

architecture rtl of peripheral_noc_router_lookup is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_noc_router_lookup_slice
    generic (
      -- Configure the payload width in bits and the link geometry.
      FLIT_WIDTH : integer := 32;
      OUTPUTS    : integer := 7
    );
    port (
      -- Clock and reset for this interface.
      clk : in    std_logic;
      rst : in    std_logic;

      -- Incoming flits and packet boundaries use the valid and ready handshake.
      in_flit  : in    std_logic_vector(FLIT_WIDTH - 1 downto 0);
      in_last  : in    std_logic;
      in_valid : in    std_logic_vector(OUTPUTS - 1 downto 0);
      in_ready : out   std_logic;

      -- Downstream validity and acceptance are tracked per channel.
      out_valid : out   std_logic_vector(OUTPUTS - 1 downto 0);
      out_last  : out   std_logic;
      out_flit  : out   std_logic_vector(FLIT_WIDTH - 1 downto 0);
      out_ready : in    std_logic_vector(OUTPUTS - 1 downto 0)
    );
  end component;

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  -- We need to track worms and directly encode the output of the
  -- current worm.
  signal worm     : std_logic_vector(OUTPUTS - 1 downto 0);
  signal nxt_worm : std_logic_vector(OUTPUTS - 1 downto 0);

  -- This is high if we are in a worm
  signal wormhole : std_logic;

  -- Extract destination from flit
  signal dest : std_logic_vector(DEST_WIDTH - 1 downto 0);
  signal d    : integer;

  -- This is the selection signal of the slave, one hot so that it
  -- directly serves as flow control valid
  signal valid : std_logic_vector(OUTPUTS - 1 downto 0);

  -- Internal handshake signals used by the FIFO control logic.
  signal in_ready_sgn : std_logic;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- This is high if we are in a worm
  wormhole <= reduce_or(worm);

  -- Extract destination from flit
  dest <= in_flit(FLIT_WIDTH - 1 downto FLIT_WIDTH - DEST_WIDTH);
  d    <= to_integer(unsigned(dest));

  -- Register slice at the output.
  u_router_lookup_slice : peripheral_noc_router_lookup_slice
    generic map (
      FLIT_WIDTH => FLIT_WIDTH,
      OUTPUTS    => OUTPUTS
    )
    port map (
      clk => clk,
      rst => rst,

      in_flit  => in_flit,
      in_last  => in_last,
      in_valid => valid,
      in_ready => in_ready_sgn,

      out_valid => out_valid,
      out_last  => out_last,
      out_flit  => out_flit,
      out_ready => out_ready
    );

  -- Use the destination table for a header and the saved route for the remaining flits.
  p_decode_destination : process (all)

    -- Destination mask for the current header.
    variable route : std_logic_vector(OUTPUTS - 1 downto 0);

  begin

    nxt_worm <= worm;
    valid    <= (others => '0');

    if (wormhole = '0') then
      -- We are waiting for a flit
      if (in_valid = '1') then
        -- This is a header. Lookup output
        if (d < DESTS) then
          route := routes(OUTPUTS * (d + 1) - 1 downto OUTPUTS * d);
        else
          route := (others => 'X');
        end if;
        valid <= route;
        if (in_ready_sgn = '1' and in_last = '0') then
          -- If we can push it further and it is not the only
          -- flit, enter a worm and store the output
          nxt_worm <= route;
        end if;
      end if;
    else                                -- if (!wormhole)
      -- We are in a worm
      -- The valid is set on the currently select output
      valid <= worm and (valid'range => in_valid);
      if (in_ready_sgn = '1' and in_last = '1') then
        -- End of worm
        nxt_worm <= (others => '0');
      end if;
    end if;

  end process p_decode_destination;

  -- Keep the packet route until the last flit passes.
  p_hold_wormhole_route : process (clk)
  begin

    if (rising_edge(clk)) then
      if (rst = '1') then
        worm <= (others => '0');
      else
        worm <= nxt_worm;
      end if;
    end if;

  end process p_hold_wormhole_route;

  in_ready <= in_ready_sgn;

end architecture rtl;
