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

-- Select one virtual channel for the shared physical data path.

entity peripheral_noc_vchannel_mux is
  generic (
    -- Configure the payload width in bits and the link geometry.
    FLIT_WIDTH : integer := 32;
    CHANNELS   : integer := 7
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
end entity peripheral_noc_vchannel_mux;

-- Select one virtual channel for the shared physical data path.

architecture rtl of peripheral_noc_vchannel_mux is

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
  signal selected     : std_logic_vector(CHANNELS - 1 downto 0);
  signal nxt_selected : std_logic_vector(CHANNELS - 1 downto 0);

  -- Requests and advance control for the round-robin arbiter.
  signal req_rr  : std_logic_vector(CHANNELS - 1 downto 0);
  signal advance : std_logic;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------
  out_valid <= in_valid and selected;
  in_ready  <= out_ready and selected;

  -- Drive the output payload and last flag from the granted channel.
  p_select_flit : process (selected, in_flit, in_last)
  begin

    out_flit <= (others => 'X');
    out_last <= 'X';

    for c in 0 to CHANNELS - 1 loop

      if (selected(c) = '1') then
        out_flit <= in_flit(c);
        out_last <= in_last(c);
      end if;

    end loop;

  end process p_select_flit;

  -- Compute a one-hot round-robin grant, retaining the current grant when disabled.
  u_arbiter_rr : peripheral_arbiter_rr
    generic map (
      N => CHANNELS
    )
    port map (
      req     => req_rr,
      en      => advance,
      gnt     => selected,
      nxt_gnt => nxt_selected
    );

  req_rr  <= in_valid and out_ready;
  advance <= '1' when (out_valid and not out_ready) = (out_valid'range => '0') else '0';

  -- Retain the selected channel between arbitration updates.
  p_hold_grant : process (clk)
  begin

    if (rising_edge(clk)) then
      if (rst = '1') then
        selected <= std_logic_vector(to_unsigned(1, CHANNELS));
      else
        selected <= nxt_selected;
      end if;
    end if;

  end process p_hold_grant;

end architecture rtl;
