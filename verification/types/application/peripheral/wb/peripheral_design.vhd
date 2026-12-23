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
--              WishBone B4 Bus Interface                                     --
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
  use work.peripheral_wb_pkg.all;

-- Declare the Wishbone component for the test harness.
package peripheral_types_design_pkg is

  -- Match the interface of the types design entity.
  component peripheral_types_design is
    generic (
      -- Configure the mesh extent, channels, buffering and peripheral address map.
      DIMENSIONS         : positive                      := 2;
      MESH_X             : positive                      := 2;
      MESH_Y             : positive                      := 2;
      MESH_Z             : positive                      := 1;
      MESH_T             : positive                      := 1;
      CHANNELS           : positive                      := 1;
      BUFFER_SIZE_IN     : positive                      := 4;
      BUFFER_SIZE_OUT    : positive                      := 4;
      WB_WORD_ADDRESSING : integer                    := 0;
      BASE_ADDR          : std_logic_vector(31 downto 0) := x"00000000"
    );
    port (
      -- Wishbone clock, active-high reset and bus transactions.
      clk_i : in    std_logic;
      rst_i : in    std_logic;
      irq   : out   std_logic;
      adr_i : in    std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      dat_i : in    std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      sel_i : in    std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
      we_i  : in    std_logic;
      cyc_i : in    std_logic;
      stb_i : in    std_logic;
      dat_o : out   std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      ack_o : out   std_logic;
      err_o : out   std_logic
    );
  end component peripheral_types_design;

end package peripheral_types_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_wb_pkg.all;

-- Wrap the NoC peripheral for Wishbone register access.

entity peripheral_types_design is
  generic (
    -- Configure the mesh extent, channels, buffering and peripheral address map.
    DIMENSIONS         : positive                      := 2;
    MESH_X             : positive                      := 2;
    MESH_Y             : positive                      := 2;
    MESH_Z             : positive                      := 1;
    MESH_T             : positive                      := 1;
    CHANNELS           : positive                      := 1;
    BUFFER_SIZE_IN     : positive                      := 4;
    BUFFER_SIZE_OUT    : positive                      := 4;
    WB_WORD_ADDRESSING : integer                       := 0;
    BASE_ADDR          : std_logic_vector(31 downto 0) := x"00000000"
  );
  port (
    -- Wishbone clock, active-high reset and bus transactions.
    clk_i : in    std_logic;
    rst_i : in    std_logic;
    irq   : out   std_logic;
    adr_i : in    std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
    dat_i : in    std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    sel_i : in    std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
    we_i  : in    std_logic;
    cyc_i : in    std_logic;
    stb_i : in    std_logic;
    dat_o : out   std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    ack_o : out   std_logic;
    err_o : out   std_logic
  );
end entity peripheral_types_design;

-- Forward mesh parameters and bus signals to the NoC instance.

architecture rtl of peripheral_types_design is

begin

  -- Connect the Wishbone register bus and interrupt to the configured mesh.
  u_noc_dut : entity work.peripheral_noc_wb
    generic map (
      DIMENSIONS         => DIMENSIONS,
      MESH_X             => MESH_X,
      MESH_Y             => MESH_Y,
      MESH_Z             => MESH_Z,
      MESH_T             => MESH_T,
      CHANNELS           => CHANNELS,
      BUFFER_SIZE_IN     => BUFFER_SIZE_IN,
      BUFFER_SIZE_OUT    => BUFFER_SIZE_OUT,
      WB_WORD_ADDRESSING => WB_WORD_ADDRESSING,
      BASE_ADDR          => BASE_ADDR
    )
    port map (
      clk_i => clk_i,
      rst_i => rst_i,
      irq   => irq,
      adr_i => adr_i,
      dat_i => dat_i,
      sel_i => sel_i,
      we_i  => we_i,
      cyc_i => cyc_i,
      stb_i => stb_i,
      dat_o => dat_o,
      ack_o => ack_o,
      err_o => err_o
    );

end architecture rtl;
