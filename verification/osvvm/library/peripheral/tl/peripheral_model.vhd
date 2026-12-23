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

library osvvm;
  use osvvm.CoveragePkg.all;
  use work.peripheral_tl_pkg.all;

-- Provide the TileLink register offsets and expected NoC readback helpers.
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

  -- Identify register, packet, interrupt and error coverage bins.
  constant COV_BIN_NODE_INFO  : natural := 0;
  constant COV_BIN_REG_RW     : natural := 1;
  constant COV_BIN_PART_WRITE : natural := 2;
  constant COV_BIN_NOC_ROUTE  : natural := 3;
  constant COV_BIN_IRQ        : natural := 4;
  constant COV_BIN_ERROR      : natural := 5;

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

  -- Assign each NoC event its own coverage bin and minimum hit count.

  procedure init_noc_cov (
    -- Track the number of hits in each coverage interval.
    variable bins : inout CovBinType
  );
  -- Increment the bin matching this NoC event.

  procedure mark_noc_bin (
    -- Track the number of hits in each coverage interval.
    variable bins : inout CovBinType;
    -- Select the coverage bin for this transaction.
    constant IDX : in natural
  );
  -- Check the minimum hit count for each NoC event.

  function all_noc_bins_covered (
    -- Inspect the coverage counters and their minimum hit counts.
    constant BINS : CovBinType
  ) return boolean;

end package peripheral_osvvm_model_pkg;

-- Calculate register addresses and pack the expected node information word.

package body peripheral_osvvm_model_pkg is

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

  -- Assign each NoC event its own coverage bin and minimum hit count.

  procedure init_noc_cov (
    -- Track the number of hits in each coverage interval.
    variable bins : inout CovBinType
  ) is
  begin

    for i in bins'range loop

      bins(i).BinVal(1) := (i, i);
      bins(i).Count     := 0;
      bins(i).AtLeast   := 1;

    end loop;

  end procedure init_noc_cov;

  -- Increment the bin matching this NoC event.

  procedure mark_noc_bin (
    -- Track the number of hits in each coverage interval.
    variable bins : inout CovBinType;
    -- Select the coverage bin for this transaction.
    constant IDX : in natural
  ) is
  begin

    for i in bins'range loop

      if IDX >= bins(i).BinVal(1).min and IDX <= bins(i).BinVal(1).max then
        bins(i).Count := bins(i).Count + 1;
        return;
      end if;

    end loop;

    -- Every event index must fall within a declared bin.
    a_no_noc_coverage_bin_for_idx : assert false
      report "No NoC coverage bin for idx " & integer'image(IDX) severity failure;

  end procedure mark_noc_bin;

  -- Check the minimum hit count for each NoC event.

  function all_noc_bins_covered (
    -- Inspect the coverage counters and their minimum hit counts.
    constant BINS : CovBinType
  ) return boolean is
  begin

    for i in BINS'range loop

      if BINS(i).Count = 0 or BINS(i).Count < BINS(i).AtLeast then
        return false;
      end if;

    end loop;

    return true;

  end function all_noc_bins_covered;

end package body peripheral_osvvm_model_pkg;
