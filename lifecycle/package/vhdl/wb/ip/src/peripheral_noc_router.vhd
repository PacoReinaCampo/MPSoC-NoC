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

-- Connect input routing stages to per-output arbitration through the request matrix.

entity peripheral_noc_router is
  generic (
    -- Configure the payload width in bits and the link geometry.
    FLIT_WIDTH      : integer := 32;
    VCHANNELS       : integer := 7;
    INPUTS          : integer := 7;
    OUTPUTS         : integer := 7;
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
end entity peripheral_noc_router;

-- Connect input routing stages to per-output arbitration through the request matrix.

architecture rtl of peripheral_noc_router is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_noc_router_input
    generic (
      -- Configure the payload width in bits and the link geometry.
      FLIT_WIDTH   : integer := 32;
      VCHANNELS    : integer := 7;
      DESTS        : integer := 8;
      OUTPUTS      : integer := 7;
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
  end component;

  component peripheral_noc_router_output
    generic (
      -- Configure the payload width in bits and the link geometry.
      FLIT_WIDTH   : integer := 32;
      VCHANNELS    : integer := 7;
      INPUTS       : integer := 7;
      BUFFER_DEPTH : integer := 4
    );
    port (
      -- Clock and reset for this interface.
      clk : in    std_logic;
      rst : in    std_logic;

      -- Incoming flits and packet boundaries use the valid and ready handshake.
      in_flit  : in    std_logic_3array_t(VCHANNELS - 1 downto 0)(INPUTS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
      in_last  : in    std_logic_matrix_t(VCHANNELS - 1 downto 0)(INPUTS - 1 downto 0);
      in_valid : in    std_logic_matrix_t(VCHANNELS - 1 downto 0)(INPUTS - 1 downto 0);
      in_ready : out   std_logic_matrix_t(VCHANNELS - 1 downto 0)(INPUTS - 1 downto 0);

      -- Outgoing payload and packet boundaries follow the selected route.
      out_flit  : out   std_logic_vector(FLIT_WIDTH - 1 downto 0);
      out_last  : out   std_logic;
      out_valid : out   std_logic_vector(VCHANNELS - 1 downto 0);
      out_ready : in    std_logic_vector(VCHANNELS - 1 downto 0)
    );
  end component;

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  -- The "switch" is just wiring (all logic is in input and
  -- output). All inputs generate their requests for the outputs and
  -- the output arbitrate between the input requests.

  -- The input valid signals are one (or zero) hot and hence share
  -- the flit signal.
  signal switch_in_flit  : std_logic_3array_t(INPUTS - 1 downto 0)(VCHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
  signal switch_in_last  : std_logic_matrix_t(INPUTS - 1 downto 0)(VCHANNELS - 1 downto 0);
  signal switch_in_valid : std_logic_3array_t(INPUTS - 1 downto 0)(VCHANNELS - 1 downto 0)(OUTPUTS - 1 downto 0);
  signal switch_in_ready : std_logic_3array_t(INPUTS - 1 downto 0)(VCHANNELS - 1 downto 0)(OUTPUTS - 1 downto 0);

  -- Outputs are fully wired to receive all input requests.
  signal switch_out_flit  : std_logic_4array_t(OUTPUTS - 1 downto 0)(VCHANNELS - 1 downto 0)(INPUTS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
  signal switch_out_last  : std_logic_3array_t(OUTPUTS - 1 downto 0)(VCHANNELS - 1 downto 0)(INPUTS - 1 downto 0);
  signal switch_out_valid : std_logic_3array_t(OUTPUTS - 1 downto 0)(VCHANNELS - 1 downto 0)(INPUTS - 1 downto 0);
  signal switch_out_ready : std_logic_3array_t(OUTPUTS - 1 downto 0)(VCHANNELS - 1 downto 0)(INPUTS - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------
  -- Create a routing stage for each incoming link.

  gen_inputs : for i in 0 to INPUTS - 1 generate
    -- The input stages
    u_noc_router_input : peripheral_noc_router_input
      generic map (
        FLIT_WIDTH   => FLIT_WIDTH,
        VCHANNELS    => VCHANNELS,
        DESTS        => DESTS,
        OUTPUTS      => OUTPUTS,
        BUFFER_DEPTH => BUFFER_SIZE_IN
      )
      port map (
        clk => clk,
        rst => rst,

        routes => routes,

        in_flit  => in_flit (i),
        in_last  => in_last (i),
        in_valid => in_valid (i),
        in_ready => in_ready (i),

        out_flit  => switch_in_flit (i),
        out_last  => switch_in_last (i),
        out_valid => switch_in_valid (i),
        out_ready => switch_in_ready (i)
      );

  end generate gen_inputs;

  -- block: inputs

  -- The switching logic

  gen_switch_outputs : for o in 0 to OUTPUTS - 1 generate
    -- Preserve channel identity across each switch connection.

    gen_switch_channels : for v in 0 to VCHANNELS - 1 generate
      -- Connect each requesting input to the selected output matrix.

      gen_switch_inputs : for i in 0 to INPUTS - 1 generate
        switch_out_flit (o)(v)(i)  <= switch_in_flit (i)(v);
        switch_out_last (o)(v)(i)  <= switch_in_last (i)(v);
        switch_out_valid (o)(v)(i) <= switch_in_valid (i)(v)(o);
        switch_in_ready (i)(v)(o)  <= switch_out_ready (o)(v)(i);
      end generate gen_switch_inputs;

    end generate gen_switch_channels;

  end generate gen_switch_outputs;

  -- Collect competing requests at each output link.

  gen_outputs : for o in 0 to OUTPUTS - 1 generate
    -- The output stages
    u_noc_router_output : peripheral_noc_router_output
      generic map (
        FLIT_WIDTH   => FLIT_WIDTH,
        VCHANNELS    => VCHANNELS,
        INPUTS       => INPUTS,
        BUFFER_DEPTH => BUFFER_SIZE_OUT
      )
      port map (
        clk => clk,
        rst => rst,

        in_flit  => switch_out_flit (o),
        in_last  => switch_out_last (o),
        in_valid => switch_out_valid (o),
        in_ready => switch_out_ready (o),

        out_flit  => out_flit (o),
        out_last  => out_last (o),
        out_valid => out_valid (o),
        out_ready => out_ready (o)
      );

  end generate gen_outputs;

end architecture rtl;
