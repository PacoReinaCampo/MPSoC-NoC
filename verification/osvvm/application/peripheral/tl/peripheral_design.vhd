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
--              Osvvm PERIPHERAL Design Wrapper                               --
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
  use work.peripheral_tl_pkg.all;

-- Declare the TileLink component for the test harness.
package peripheral_osvvm_design_pkg is

  -- Match the interface of the osvvm design entity.
  component peripheral_osvvm_design is
    generic (
      -- Configure the mesh extent, channels, buffering and peripheral address map.
      DIMENSIONS      : positive                      := 2;
      MESH_X          : positive                      := 2;
      MESH_Y          : positive                      := 2;
      MESH_Z          : positive                      := 1;
      MESH_T          : positive                      := 1;
      CHANNELS        : positive                      := 1;
      BUFFER_SIZE_IN  : positive                      := 4;
      BUFFER_SIZE_OUT : positive                      := 4;
      SOURCE_WIDTH    : positive                      := 4;
      BASE_ADDR       : std_logic_vector(31 downto 0) := x"00000000"
    );
    port (
      -- TileLink clock, active-high reset and request controls.
      clk       : in    std_logic;
      rst       : in    std_logic;
      irq       : out   std_logic;
      a_valid   : in    std_logic;
      a_ready   : out   std_logic;
      a_opcode  : in    std_logic_vector(2 downto 0);
      a_param   : in    std_logic_vector(2 downto 0);
      a_size    : in    std_logic_vector(2 downto 0);
      a_source  : in    std_logic_vector(SOURCE_WIDTH - 1 downto 0);
      a_address : in    std_logic_vector(31 downto 0);
      a_mask    : in    std_logic_vector(3 downto 0);
      a_data    : in    std_logic_vector(31 downto 0);
      a_corrupt : in    std_logic;
      d_valid   : out   std_logic;
      d_ready   : in    std_logic;
      d_opcode  : out   std_logic_vector(2 downto 0);
      d_param   : out   std_logic_vector(1 downto 0);
      d_size    : out   std_logic_vector(2 downto 0);
      d_source  : out   std_logic_vector(SOURCE_WIDTH - 1 downto 0);
      d_sink    : out   std_logic;
      d_denied  : out   std_logic;
      d_data    : out   std_logic_vector(31 downto 0);
      d_corrupt : out   std_logic
    );
  end component peripheral_osvvm_design;

end package peripheral_osvvm_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_tl_pkg.all;

-- Wrap the NoC peripheral for TileLink register access.

entity peripheral_osvvm_design is
  generic (
    -- Configure the mesh extent, channels, buffering and peripheral address map.
    DIMENSIONS      : positive                      := 2;
    MESH_X          : positive                      := 2;
    MESH_Y          : positive                      := 2;
    MESH_Z          : positive                      := 1;
    MESH_T          : positive                      := 1;
    CHANNELS        : positive                      := 1;
    BUFFER_SIZE_IN  : positive                      := 4;
    BUFFER_SIZE_OUT : positive                      := 4;
    SOURCE_WIDTH    : positive                      := 4;
    BASE_ADDR       : std_logic_vector(31 downto 0) := x"00000000"
  );
  port (
    -- TileLink clock, active-high reset and request controls.
    clk       : in    std_logic;
    rst       : in    std_logic;
    irq       : out   std_logic;
    a_valid   : in    std_logic;
    a_ready   : out   std_logic;
    a_opcode  : in    std_logic_vector(2 downto 0);
    a_param   : in    std_logic_vector(2 downto 0);
    a_size    : in    std_logic_vector(2 downto 0);
    a_source  : in    std_logic_vector(SOURCE_WIDTH - 1 downto 0);
    a_address : in    std_logic_vector(31 downto 0);
    a_mask    : in    std_logic_vector(3 downto 0);
    a_data    : in    std_logic_vector(31 downto 0);
    a_corrupt : in    std_logic;
    d_valid   : out   std_logic;
    d_ready   : in    std_logic;
    d_opcode  : out   std_logic_vector(2 downto 0);
    d_param   : out   std_logic_vector(1 downto 0);
    d_size    : out   std_logic_vector(2 downto 0);
    d_source  : out   std_logic_vector(SOURCE_WIDTH - 1 downto 0);
    d_sink    : out   std_logic;
    d_denied  : out   std_logic;
    d_data    : out   std_logic_vector(31 downto 0);
    d_corrupt : out   std_logic
  );
end entity peripheral_osvvm_design;

-- Forward mesh parameters and bus signals to the NoC instance.

architecture rtl of peripheral_osvvm_design is

begin

  -- Connect the TileLink register bus and interrupt to the configured mesh.
  u_noc_dut : entity work.peripheral_noc_tl
    generic map (
      DIMENSIONS      => DIMENSIONS,
      MESH_X          => MESH_X,
      MESH_Y          => MESH_Y,
      MESH_Z          => MESH_Z,
      MESH_T          => MESH_T,
      CHANNELS        => CHANNELS,
      BUFFER_SIZE_IN  => BUFFER_SIZE_IN,
      BUFFER_SIZE_OUT => BUFFER_SIZE_OUT,
      SOURCE_WIDTH    => SOURCE_WIDTH,
      BASE_ADDR       => BASE_ADDR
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

end architecture rtl;
