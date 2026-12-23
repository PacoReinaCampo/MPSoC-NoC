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
  use ieee.math_real.all;
  use work.vhdl_pkg.all;

-- Buffer each virtual channel before destination lookup.

entity peripheral_noc_router_input is
  generic (
    -- Configure the payload width in bits and the link geometry.
    FLIT_WIDTH   : integer := 32;
    VCHANNELS    : integer := 1;
    DESTS        : integer := 1;
    OUTPUTS      : integer := 1;
    BUFFER_DEPTH : integer := 4
  );
  port (
    -- Clock and reset for this interface.
    clk : in    std_logic;
    rst : in    std_logic;

    -- Each destination selects one slice of the output port mask table.
    routes : in    std_logic_vector(OUTPUTS * DESTS - 1 downto 0);

    -- Incoming flits and packet boundaries use the valid and ready handshake.
    in_flit  : in    std_logic_vector(FLIT_WIDTH - 1 downto 0);
    in_last  : in    std_logic;
    in_valid : in    std_logic_vector(VCHANNELS - 1 downto 0);
    in_ready : out   std_logic_vector(VCHANNELS - 1 downto 0);

    -- Downstream validity and acceptance are tracked per channel.
    out_valid : out   std_logic_matrix_t(VCHANNELS - 1 downto 0)(OUTPUTS - 1 downto 0);
    out_last  : out   std_logic_vector(VCHANNELS - 1 downto 0);
    out_flit  : out   std_logic_matrix_t(VCHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
    out_ready : in    std_logic_matrix_t(VCHANNELS - 1 downto 0)(OUTPUTS - 1 downto 0)
  );
end entity peripheral_noc_router_input;

-- Buffer each virtual channel before destination lookup.

architecture rtl of peripheral_noc_router_input is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_noc_buffer
    generic (
      -- Configure the payload width in bits and the link geometry.
      FLIT_WIDTH : integer := 32;
      DEPTH      : integer := 16
    );
    port (
      -- the width of the index
      clk : in    std_logic;
      rst : in    std_logic;

      -- FIFO input side
      in_flit  : in    std_logic_vector(FLIT_WIDTH - 1 downto 0);
      in_last  : in    std_logic;
      in_valid : in    std_logic;
      in_ready : out   std_logic;

      -- FIFO output side
      out_flit  : out   std_logic_vector(FLIT_WIDTH - 1 downto 0);
      out_last  : out   std_logic;
      out_valid : out   std_logic;
      out_ready : in    std_logic;

      -- Report packet length when complete-packet buffering is enabled.
      packet_size : out   std_logic_vector(integer(log2(real(DEPTH))) downto 0)
    );
  end component;

  component peripheral_noc_router_lookup
    generic (
      -- Configure the payload width in bits and the link geometry.
      FLIT_WIDTH : integer := 32;
      DESTS      : integer := 1;
      OUTPUTS    : integer := 1
    );
    port (
      -- Clock and reset for this interface.
      clk : in    std_logic;
      rst : in    std_logic;

      -- Each destination selects one slice of the output port mask table.
      routes : in    std_logic_vector(OUTPUTS * DESTS - 1 downto 0);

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
  end component;

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------
  -- Buffered input flits and their channel handshakes.
  signal buffer_flit  : std_logic_matrix_t(VCHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
  signal buffer_last  : std_logic_vector(VCHANNELS - 1 downto 0);
  signal buffer_valid : std_logic_vector(VCHANNELS - 1 downto 0);
  signal buffer_ready : std_logic_vector(VCHANNELS - 1 downto 0);

------------------------------------------------------------------------------
-- Module Body
------------------------------------------------------------------------------

begin

  -- Give each virtual channel its own buffer and route selection.

  gen_input_channel : for v in 0 to VCHANNELS - 1 generate
    -- Queue flits in RAM with a bypass path to the extra output slot.
    u_buffer : peripheral_noc_buffer
      generic map (
        FLIT_WIDTH => FLIT_WIDTH,
        DEPTH      => BUFFER_DEPTH
      )
      port map (
        clk => clk,
        rst => rst,

        in_flit  => in_flit,
        in_last  => in_last,
        in_valid => in_valid (v),
        in_ready => in_ready (v),

        out_flit  => buffer_flit (v),
        out_last  => buffer_last (v),
        out_valid => buffer_valid (v),
        out_ready => buffer_ready (v),

        packet_size => open
      );

    -- Decode the header destination and retain its route through the packet.
    u_router_lookup : peripheral_noc_router_lookup
      generic map (
        FLIT_WIDTH => FLIT_WIDTH,
        DESTS      => DESTS,
        OUTPUTS    => OUTPUTS
      )
      port map (
        clk => clk,
        rst => rst,

        routes => routes,

        in_flit  => buffer_flit (v),
        in_last  => buffer_last (v),
        in_valid => buffer_valid (v),
        in_ready => buffer_ready (v),

        out_flit  => out_flit (v),
        out_last  => out_last (v),
        out_valid => out_valid (v),
        out_ready => out_ready (v)
      );

  end generate gen_input_channel;

end architecture rtl;
