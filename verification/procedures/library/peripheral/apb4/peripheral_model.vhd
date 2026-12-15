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
--              AMBA4 APB4 Bus Interface                                      --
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
use work.peripheral_apb4_pkg.all;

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

  function noc_tile_addr(
    base_addr : std_logic_vector(31 downto 0);
    tile      : natural;
    reg_off   : natural
  ) return std_logic_vector;

  function noc_exp_node_info(
    dims   : positive;
    mesh_x : positive;
    mesh_y : positive;
    mesh_z : positive;
    mesh_t : positive;
    tile   : natural
  ) return std_logic_vector;

  procedure check_noc_word(
    constant label_s : in string;
    constant got_val : in std_logic_vector(31 downto 0);
    constant exp_val : in std_logic_vector(31 downto 0)
  );

  procedure check_noc_bit(
    constant label_s : in string;
    constant got_bit : in std_logic;
    constant exp_bit : in std_logic
  );

end package peripheral_types_model_pkg;

package body peripheral_types_model_pkg is

  function noc_tile_addr(
    base_addr : std_logic_vector(31 downto 0);
    tile      : natural;
    reg_off   : natural
  ) return std_logic_vector is
  begin
    return std_logic_vector(unsigned(base_addr) + to_unsigned(tile * NOC_TILE_STRIDE + reg_off, 32));
  end function;

  function noc_exp_node_info(
    dims   : positive;
    mesh_x : positive;
    mesh_y : positive;
    mesh_z : positive;
    mesh_t : positive;
    tile   : natural
  ) return std_logic_vector is
    variable z4 : std_logic_vector(3 downto 0);
    variable t4 : std_logic_vector(3 downto 0);
  begin
    if dims >= 3 then
      z4 := std_logic_vector(to_unsigned(mesh_z, 4));
    else
      z4 := (others => '0');
    end if;
    if dims = 4 then
      t4 := std_logic_vector(to_unsigned(mesh_t, 4));
    else
      t4 := (others => '0');
    end if;
    return t4 & z4 &
           std_logic_vector(to_unsigned(mesh_y, 8)) &
           std_logic_vector(to_unsigned(mesh_x, 8)) &
           std_logic_vector(to_unsigned(tile, 8));
  end function;

  procedure check_noc_word(
    constant label_s : in string;
    constant got_val : in std_logic_vector(31 downto 0);
    constant exp_val : in std_logic_vector(31 downto 0)
  ) is
  begin
    assert got_val = exp_val
      report "NoC APB4 word mismatch in " & label_s &
             " got=" & to_hstring(got_val) & " exp=" & to_hstring(exp_val)
      severity failure;
  end procedure;

  procedure check_noc_bit(
    constant label_s : in string;
    constant got_bit : in std_logic;
    constant exp_bit : in std_logic
  ) is
  begin
    assert got_bit = exp_bit
      report "NoC APB4 bit mismatch in " & label_s &
             " got=" & std_logic'image(got_bit) & " exp=" & std_logic'image(exp_bit)
      severity failure;
  end procedure;

end package body peripheral_types_model_pkg;
