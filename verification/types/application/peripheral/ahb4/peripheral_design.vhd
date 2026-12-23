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
--              Types PERIPHERAL Design Wrapper                               --
--              AMBA4 AHB-Lite Bus Interface                                  --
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
  use work.peripheral_ahb4_pkg.all;

-- Declare the AHB4 component for the test harness.
package peripheral_types_design_pkg is

  -- Match the interface of the types design entity.
  component peripheral_types_design is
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
      BASE_ADDR       : std_logic_vector(31 downto 0) := x"00000000"
    );
    port (
      -- AHB clock, active-low reset and transfer controls.
      hclk      : in    std_logic;
      hresetn   : in    std_logic;
      irq       : out   std_logic;
      hsel      : in    std_logic;
      haddr     : in    std_logic_vector(31 downto 0);
      htrans    : in    std_logic_vector(1 downto 0);
      hwrite    : in    std_logic;
      hsize     : in    std_logic_vector(2 downto 0);
      hburst    : in    std_logic_vector(2 downto 0);
      hprot     : in    std_logic_vector(3 downto 0);
      hmastlock : in    std_logic;
      hwdata    : in    std_logic_vector(31 downto 0);
      hready    : in    std_logic;
      hrdata    : out   std_logic_vector(31 downto 0);
      hreadyout : out   std_logic;
      hresp     : out   std_logic
    );
  end component peripheral_types_design;

end package peripheral_types_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_ahb4_pkg.all;

-- Wrap the NoC peripheral for AHB4 register access.

entity peripheral_types_design is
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
    BASE_ADDR       : std_logic_vector(31 downto 0) := x"00000000"
  );
  port (
    -- AHB clock, active-low reset and transfer controls.
    hclk      : in    std_logic;
    hresetn   : in    std_logic;
    irq       : out   std_logic;
    hsel      : in    std_logic;
    haddr     : in    std_logic_vector(31 downto 0);
    htrans    : in    std_logic_vector(1 downto 0);
    hwrite    : in    std_logic;
    hsize     : in    std_logic_vector(2 downto 0);
    hburst    : in    std_logic_vector(2 downto 0);
    hprot     : in    std_logic_vector(3 downto 0);
    hmastlock : in    std_logic;
    hwdata    : in    std_logic_vector(31 downto 0);
    hready    : in    std_logic;
    hrdata    : out   std_logic_vector(31 downto 0);
    hreadyout : out   std_logic;
    hresp     : out   std_logic
  );
end entity peripheral_types_design;

-- Forward mesh parameters and bus signals to the NoC instance.

architecture rtl of peripheral_types_design is

begin

  -- Connect the AHB4 register bus and interrupt to the configured mesh.
  u_noc_dut : entity work.peripheral_noc_ahb4
    generic map (
      DIMENSIONS      => DIMENSIONS,
      MESH_X          => MESH_X,
      MESH_Y          => MESH_Y,
      MESH_Z          => MESH_Z,
      MESH_T          => MESH_T,
      CHANNELS        => CHANNELS,
      BUFFER_SIZE_IN  => BUFFER_SIZE_IN,
      BUFFER_SIZE_OUT => BUFFER_SIZE_OUT,
      BASE_ADDR       => BASE_ADDR
    )
    port map (
      hclk      => hclk,
      hresetn   => hresetn,
      irq       => irq,
      hsel      => hsel,
      haddr     => haddr,
      htrans    => htrans,
      hwrite    => hwrite,
      hsize     => hsize,
      hburst    => hburst,
      hprot     => hprot,
      hmastlock => hmastlock,
      hwdata    => hwdata,
      hready    => hready,
      hrdata    => hrdata,
      hreadyout => hreadyout,
      hresp     => hresp
    );

end architecture rtl;
