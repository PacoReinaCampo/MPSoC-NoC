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
--              Osvvm PERIPHERAL Model Package & Coverage                     --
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
library osvvm;
use osvvm.CoveragePkg.all;
use work.peripheral_axi4_pkg.all;

package peripheral_osvvm_model_pkg is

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

  constant COV_BIN_NODE_INFO  : natural := 0;
  constant COV_BIN_REG_RW     : natural := 1;
  constant COV_BIN_PART_WRITE : natural := 2;
  constant COV_BIN_NOC_ROUTE  : natural := 3;
  constant COV_BIN_IRQ        : natural := 4;
  constant COV_BIN_ERROR      : natural := 5;

  procedure init_noc_cov(
    variable bins : inout CovBinType
  );
  procedure mark_noc_bin(
    variable bins : inout CovBinType;
    constant idx  : in natural
  );
  function all_noc_bins_covered(bins : CovBinType) return boolean;

end package peripheral_osvvm_model_pkg;

package body peripheral_osvvm_model_pkg is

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

  procedure init_noc_cov(
    variable bins : inout CovBinType
  ) is
  begin
    for i in bins'range loop
      bins(i).BinVal(1) := (i, i);
      bins(i).Count     := 0;
      bins(i).AtLeast   := 1;
    end loop;
  end procedure;

  procedure mark_noc_bin(
    variable bins : inout CovBinType;
    constant idx  : in natural
  ) is
  begin
    for i in bins'range loop
      if idx >= bins(i).BinVal(1).min and idx <= bins(i).BinVal(1).max then
        bins(i).Count := bins(i).Count + 1;
        return;
      end if;
    end loop;
    assert false report "No NoC coverage bin for idx " & integer'image(idx) severity failure;
  end procedure;

  function all_noc_bins_covered(bins : CovBinType) return boolean is
  begin
    for i in bins'range loop
      if bins(i).Count = 0 or bins(i).Count < bins(i).AtLeast then
        return false;
      end if;
    end loop;
    return true;
  end function;

end package body peripheral_osvvm_model_pkg;
