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

-- Select the output channel by packet class and hold the selection through the last flit.

entity peripheral_noc_demux is
  generic (
    -- Configure the payload width in bits and the link geometry.
    FLIT_WIDTH : integer := 32;
    CHANNELS   : integer := 7;

    -- Map each packet class to a channel selection.
    MAPPING : std_logic_vector(63 downto 0) := (others => 'X')
  );
  port (
    -- Clock and reset for this interface.
    clk : in    std_logic;
    rst : in    std_logic;

    -- Incoming flits and packet boundaries use the valid and ready handshake.
    in_flit  : in    std_logic_vector(FLIT_WIDTH - 1 downto 0);
    in_last  : in    std_logic;
    in_valid : in    std_logic;
    in_ready : out   std_logic;

    -- Outgoing payload and packet boundaries follow the selected route.
    out_flit  : out   std_logic_matrix_t(CHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
    out_last  : out   std_logic_vector(CHANNELS - 1 downto 0);
    out_valid : out   std_logic_vector(CHANNELS - 1 downto 0);
    out_ready : in    std_logic_vector(CHANNELS - 1 downto 0)
  );
end entity peripheral_noc_demux;

-- Select the output channel by packet class and hold the selection through the last flit.

architecture rtl of peripheral_noc_demux is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------
  -- Bounds of the class field in the incoming header.
  constant CLASS_MSB : integer := 26;
  constant CLASS_LSB : integer := 24;

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------
  -- Current and next route masks for a multi-flit packet.
  signal active_channels     : std_logic_vector(CHANNELS - 1 downto 0);
  signal nxt_active_channels : std_logic_vector(CHANNELS - 1 downto 0);

  -- Class field extracted from the packet header.
  signal packet_class : std_logic_vector(2 downto 0);
  signal selected     : std_logic_vector(CHANNELS - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------
  packet_class <= in_flit(CLASS_MSB downto CLASS_LSB);

  -- Map the header class to a channel selection mask.
  p_decode_class : process (packet_class)

    -- Class-dependent output selection.
    variable selection : std_logic_vector(CHANNELS - 1 downto 0);

  begin

    selection := MAPPING(8 * to_integer(unsigned(packet_class)) + CHANNELS - 1 downto
                         8 * to_integer(unsigned(packet_class)));

    if (selection = (selection'range => '0')) then
      selection := std_logic_vector(to_unsigned(1, CHANNELS));
    end if;

    selected <= selection;

  end process p_decode_class;

  -- Build one data path for each channel.

  gen_output_channel : for i in CHANNELS - 1 downto 0 generate
    out_flit(i) <= in_flit;
  end generate gen_output_channel;

  out_last <= (out_last'range => in_last);

  -- Use the saved channel during the remaining flits of a packet.
  p_select_route : process (active_channels, in_valid, in_last, out_ready, selected)
  begin

    nxt_active_channels <= active_channels;

    out_valid <= (others => '0');
    in_ready  <= '0';

    if (active_channels = (active_channels'range => '0')) then
      in_ready  <= reduce_or(selected and out_ready);
      out_valid <= selected and (out_valid'range => in_valid);

      if (in_valid = '1' and in_last = '0') then
        nxt_active_channels <= selected;
      end if;
    else
      in_ready  <= reduce_or(active_channels and out_ready);
      out_valid <= active_channels and (out_valid'range => in_valid);

      if (in_valid = '1' and in_last = '1') then
        nxt_active_channels <= (others => '0');
      end if;
    end if;

  end process p_select_route;

  -- Register the route selection and clear it on reset.
  p_hold_route : process (clk)
  begin

    if (rising_edge(clk)) then
      if (rst = '1') then
        active_channels <= (others => '0');
      else
        active_channels <= nxt_active_channels;
      end if;
    end if;

  end process p_hold_route;

end architecture rtl;
