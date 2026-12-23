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
--   Andreas Lankes <andreas.lankes@tum.de>
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;

-- Arbitrate input channels and retain the selected channel until the last flit of each packet.

entity peripheral_noc_mux is
  generic (
    -- Configure the payload width in bits and the link geometry.
    FLIT_WIDTH : integer := 32;
    CHANNELS   : integer := 2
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
    out_valid : out   std_logic;
    out_ready : in    std_logic
  );
end entity peripheral_noc_mux;

-- Arbitrate input channels and retain the selected channel until the last flit of each packet.

architecture rtl of peripheral_noc_mux is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_arbiter_rr
    generic (
      -- Number of requesters competing for the grant.
      N : integer := 2
    );
    port (
      -- Request and grant masks share the same requester bit order.
      req     : in    std_logic_vector(N - 1 downto 0);
      en      : in    std_logic;
      gnt     : in    std_logic_vector(N - 1 downto 0);
      nxt_gnt : out   std_logic_vector(N - 1 downto 0)
    );
  end component;

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------
  -- Channel selection for the current flit.
  signal selected : std_logic_vector(CHANNELS - 1 downto 0);
  signal active   : std_logic_vector(CHANNELS - 1 downto 0);

  -- Track whether a packet owns the current route.
  signal active_route     : std_logic;
  signal nxt_active_route : std_logic;

  -- Only idle, ready routes may request a new grant.
  signal req_masked : std_logic_vector(CHANNELS - 1 downto 0);

  -- Internal last flag used to release the selected route.
  signal out_last_sgn : std_logic;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------
  req_masked <= (req_masked'range => not active_route and out_ready) and in_valid;

  -- Drive the output payload and last flag from the granted channel.
  p_select_flit : process (selected, in_flit, in_last)
  begin

    out_flit     <= (others => '0');
    out_last_sgn <= '0';

    for c in 0 to CHANNELS - 1 loop

      if (selected(c) = '1') then
        out_flit     <= in_flit(c);
        out_last_sgn <= in_last(c);
      end if;

    end loop;

  end process p_select_flit;

  -- Choose when the current packet may release its input grant.
  p_next_route : process (active_route, in_valid, out_ready, active, out_last_sgn, selected)
  begin

    nxt_active_route <= active_route;
    in_ready         <= (others => '0');

    if (active_route = '1') then
      if (reduce_or(in_valid and active) = '1' and out_ready = '1') then
        in_ready  <= active;
        out_valid <= '1';
        if (out_last_sgn = '1') then
          nxt_active_route <= '0';
        end if;
      else
        out_valid <= '0';
        in_ready  <= (others => '0');
      end if;
    else
      out_valid <= '0';
      if (reduce_or(in_valid) = '1' and out_ready = '1') then
        out_valid        <= '1';
        nxt_active_route <= not out_last_sgn;
        in_ready         <= selected;
      end if;
    end if;

  end process p_next_route;

  -- Register the route selection and clear it on reset.
  p_hold_route : process (clk)
  begin

    if (rising_edge(clk)) then
      if (rst = '1') then
        active_route <= '0';
        active       <= std_logic_vector(to_unsigned(1, CHANNELS));
      else
        active_route <= nxt_active_route;
        active       <= selected;
      end if;
    end if;

  end process p_hold_route;

  -- Connect the channel buffer to its route lookup stage.
  u_arb_rr : peripheral_arbiter_rr
    generic map (
      N => CHANNELS
    )
    port map (
      nxt_gnt => selected,
      req     => req_masked,
      gnt     => active,
      en      => '1'
    );

  out_last <= out_last_sgn;

end architecture rtl;
