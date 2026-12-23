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
--              Procedures PERIPHERAL Model Package & Reference               --
--              AMBA4 AXI4 Bus Interface                                      --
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
  use work.peripheral_axi4_pkg.all;

-- Provide the AXI4 register offsets and expected NoC readback helpers.
package peripheral_types_model_pkg is

  -- Per-tile 32-byte NoC register offsets
  constant NOC_TILE_STRIDE : natural := 32;
  constant REG_TX_DATA     : natural := 0;
  constant REG_TX_DEST     : natural := 4;
  constant REG_COMMAND     : natural := 8;
  constant REG_RX_DATA     : natural := 12;
  constant REG_RX_SOURCE   : natural := 16;
  constant REG_STATUS      : natural := 20;
  constant REG_IRQ_ENABLE  : natural := 24;
  constant REG_NODE_INFO   : natural := 28;

  -- Add the tile stride and register offset to the bus base address.

  function noc_tile_addr (
    -- Supply the peripheral base, tile index and byte offset.
    constant BASE_ADDR : std_logic_vector(31 downto 0);
    constant TILE      : natural;
    constant REG_OFF   : natural
  ) return std_logic_vector;

  -- Pack the active mesh dimensions and tile number into the expected register value.

  function noc_exp_node_info (
    -- Describe the mesh dimensions and tile encoded in the node information word.
    constant DIMS   : positive;
    constant MESH_X : positive;
    constant MESH_Y : positive;
    constant MESH_Z : positive;
    constant MESH_T : positive;
    constant TILE   : natural
  ) return std_logic_vector;

  -- Compare the complete register value with the expected word.

  procedure check_noc_word (
    -- Supply diagnostic context and the values to compare.
    constant LABEL_S : in string;
    constant GOT_VAL : in std_logic_vector(31 downto 0);
    constant EXP_VAL : in std_logic_vector(31 downto 0)
  );

  -- Compare a single status bit with its expected value.

  procedure check_noc_bit (
    -- Supply diagnostic context and the values to compare.
    constant LABEL_S : in string;
    constant GOT_BIT : in std_logic;
    constant EXP_BIT : in std_logic
  );

end package peripheral_types_model_pkg;

-- Calculate register addresses and pack the expected node information word.

package body peripheral_types_model_pkg is

  -- Add the tile stride and register offset to the bus base address.

  function noc_tile_addr (
    -- Supply the peripheral base, tile index and byte offset.
    constant BASE_ADDR : std_logic_vector(31 downto 0);
    constant TILE      : natural;
    constant REG_OFF   : natural
  ) return std_logic_vector is
  begin

    return std_logic_vector(unsigned(BASE_ADDR) + to_unsigned(TILE * NOC_TILE_STRIDE + REG_OFF, 32));

  end function noc_tile_addr;

  -- Pack the active mesh dimensions and tile number into the expected register value.

  function noc_exp_node_info (
    -- Describe the mesh dimensions and tile encoded in the node information word.
    constant DIMS   : positive;
    constant MESH_X : positive;
    constant MESH_Y : positive;
    constant MESH_Z : positive;
    constant MESH_T : positive;
    constant TILE   : natural
  ) return std_logic_vector is

    -- Encode the optional mesh axes as four-bit fields.
    variable z4 : std_logic_vector(3 downto 0);
    variable t4 : std_logic_vector(3 downto 0);

  begin

    if DIMS >= 3 then
      z4 := std_logic_vector(to_unsigned(MESH_Z, 4));
    else
      z4 := (others => '0');
    end if;

    if DIMS = 4 then
      t4 := std_logic_vector(to_unsigned(MESH_T, 4));
    else
      t4 := (others => '0');
    end if;

    return t4 & z4 &
           std_logic_vector(to_unsigned(MESH_Y, 8)) &
           std_logic_vector(to_unsigned(MESH_X, 8)) &
           std_logic_vector(to_unsigned(TILE, 8));

  end function noc_exp_node_info;

  -- Compare the complete register value with the expected word.

  procedure check_noc_word (
    -- Supply diagnostic context and the values to compare.
    constant LABEL_S : in string;
    constant GOT_VAL : in std_logic_vector(31 downto 0);
    constant EXP_VAL : in std_logic_vector(31 downto 0)
  ) is
  begin

    -- Check all bits of the register readback.
    a_noc_axi4_word : assert GOT_VAL = EXP_VAL
      report "NoC AXI4 word mismatch in " & LABEL_S &
             " got=" & to_hstring(GOT_VAL) & " exp=" & to_hstring(EXP_VAL)
      severity failure;

  end procedure check_noc_word;

  -- Compare a single status bit with its expected value.

  procedure check_noc_bit (
    -- Supply diagnostic context and the values to compare.
    constant LABEL_S : in string;
    constant GOT_BIT : in std_logic;
    constant EXP_BIT : in std_logic
  ) is
  begin

    -- Check the selected status bit.
    a_noc_axi4_bit : assert GOT_BIT = EXP_BIT
      report "NoC AXI4 bit mismatch in " & LABEL_S &
             " got=" & std_logic'image(GOT_BIT) & " exp=" & std_logic'image(EXP_BIT)
      severity failure;

  end procedure check_noc_bit;

end package body peripheral_types_model_pkg;
