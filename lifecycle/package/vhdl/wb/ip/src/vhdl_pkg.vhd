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
--              Package                                                       --
--              Hardware Description Language                                 --
--              Bus Interface                                                 --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2017-2018 by the author(s)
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
  use ieee.math_real.all;

-- Provide unconstrained mesh arrays and shared logic-vector operations.
package vhdl_pkg is

  ------------------------------------------------------------------------------
  -- Types
  ------------------------------------------------------------------------------
  -- Represent a matrix of logic bits with bounds set at the point of use.

  type std_logic_matrix_t is array (natural range <>) of std_logic_vector;

  -- Represent 3 nested array dimensions with bounds set at the point of use.

  type std_logic_3array_t is array (natural range <>) of std_logic_matrix_t;

  -- Represent 4 nested array dimensions with bounds set at the point of use.

  type std_logic_4array_t is array (natural range <>) of std_logic_3array_t;

  -- Represent 5 nested array dimensions with bounds set at the point of use.

  type std_logic_5array_t is array (natural range <>) of std_logic_4array_t;

  -- Represent 6 nested array dimensions with bounds set at the point of use.

  type std_logic_6array_t is array (natural range <>) of std_logic_5array_t;

  -- Represent 7 nested array dimensions with bounds set at the point of use.

  type std_logic_7array_t is array (natural range <>) of std_logic_6array_t;

  -- Represent 8 nested array dimensions with bounds set at the point of use.

  type std_logic_8array_t is array (natural range <>) of std_logic_7array_t;

  -- Represent 9 nested array dimensions with bounds set at the point of use.

  type std_logic_9array_t is array (natural range <>) of std_logic_8array_t;

  -- Two coordinates index a logic bit.

  type xy_std_logic_t is array (natural range <>, natural range <>) of std_logic;

  -- Two coordinates index a logic vector.

  type xy_std_logic_vector_t is array (natural range <>, natural range <>) of std_logic_vector;

  -- Two coordinates index a matrix of logic bits.

  type xy_std_logic_matrix_t is array (natural range <>, natural range <>) of std_logic_matrix_t;

  -- Two coordinates index 3 nested array dimensions.

  type xy_std_logic_3array_t is array (natural range <>, natural range <>) of std_logic_3array_t;

  -- Two coordinates index 4 nested array dimensions.

  type xy_std_logic_4array_t is array (natural range <>, natural range <>) of std_logic_4array_t;

  -- Two coordinates index 5 nested array dimensions.

  type xy_std_logic_5array_t is array (natural range <>, natural range <>) of std_logic_5array_t;

  -- Two coordinates index 6 nested array dimensions.

  type xy_std_logic_6array_t is array (natural range <>, natural range <>) of std_logic_6array_t;

  -- Two coordinates index 7 nested array dimensions.

  type xy_std_logic_7array_t is array (natural range <>, natural range <>) of std_logic_7array_t;

  -- Two coordinates index 8 nested array dimensions.

  type xy_std_logic_8array_t is array (natural range <>, natural range <>) of std_logic_8array_t;

  -- Two coordinates index 9 nested array dimensions.

  type xy_std_logic_9array_t is array (natural range <>, natural range <>) of std_logic_9array_t;

  -- Three coordinates index a logic bit.

  type xyz_std_logic_t is array (natural range <>, natural range <>, natural range <>) of std_logic;

  -- Three coordinates index a logic vector.

  type xyz_std_logic_vector_t is array (natural range <>, natural range <>, natural range <>) of std_logic_vector;

  -- Three coordinates index a matrix of logic bits.

  type xyz_std_logic_matrix_t is array (natural range <>, natural range <>, natural range <>) of std_logic_matrix_t;

  -- Three coordinates index 3 nested array dimensions.

  type xyz_std_logic_3array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_3array_t;

  -- Three coordinates index 4 nested array dimensions.

  type xyz_std_logic_4array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_4array_t;

  -- Three coordinates index 5 nested array dimensions.

  type xyz_std_logic_5array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_5array_t;

  -- Three coordinates index 6 nested array dimensions.

  type xyz_std_logic_6array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_6array_t;

  -- Three coordinates index 7 nested array dimensions.

  type xyz_std_logic_7array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_7array_t;

  -- Three coordinates index 8 nested array dimensions.

  type xyz_std_logic_8array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_8array_t;

  -- Three coordinates index 9 nested array dimensions.

  type xyz_std_logic_9array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_9array_t;

  -- Represent the Boolean result as one logic bit.

  function to_stdlogic (
    -- Boolean value to convert.
    input          : boolean
  ) return std_logic;
  -- Fold the input bits in index order using the declared initial accumulator.

  function reduce_and (
    -- Input vector in its declared index order.
    reduce_and_in   : std_logic_vector
  ) return std_logic;
  -- Fold the input bits in index order using the declared initial accumulator.

  function reduce_nand (
    -- Input vector in its declared index order.
    reduce_nand_in : std_logic_vector
  ) return std_logic;
  -- Fold the input bits in index order using the declared initial accumulator.

  function reduce_nor (
    -- Input vector in its declared index order.
    reduce_nor_in   : std_logic_vector
  ) return std_logic;
  -- Fold the input bits in index order using the declared initial accumulator.

  function reduce_or (
    -- Input vector in its declared index order.
    reduce_or_in     : std_logic_vector
  ) return std_logic;
  -- Fold the input bits in index order using the declared initial accumulator.

  function reduce_xor (
    -- Input vector in its declared index order.
    reduce_xor_in   : std_logic_vector
  ) return std_logic;
  -- Choose between the integer alternatives using the selection input.

  function ternary (
    -- Operands and selection inputs.
    a : integer;
    b : integer;
    selection : integer
  ) return integer;

end vhdl_pkg;

package body vhdl_pkg is

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------
  -- Represent the Boolean result as one logic bit.

  function to_stdlogic (
    -- Boolean value to convert.
    input : boolean
  ) return std_logic is
  begin

    if input then
      return('1');
    else
      return('0');
    end if;

  end function to_stdlogic;

  -- Fold the input bits in index order using the declared initial accumulator.

  function reduce_and (
    -- Vector to fold in index order.
    reduce_and_in : std_logic_vector
  ) return std_logic is

    -- Accumulate one input bit per iteration.
    variable reduce_and_out : std_logic := '0';

  begin

    for i in reduce_and_in'range loop

      reduce_and_out := reduce_and_out and reduce_and_in(i);

    end loop;

    return reduce_and_out;

  end reduce_and;

  -- Fold the input bits in index order using the declared initial accumulator.

  function reduce_nand (
    -- Vector to fold in index order.
    reduce_nand_in : std_logic_vector
  ) return std_logic is

    -- Accumulate one input bit per iteration.
    variable reduce_nand_out : std_logic := '0';

  begin

    for i in reduce_nand_in'range loop

      reduce_nand_out := reduce_nand_out nand reduce_nand_in(i);

    end loop;

    return reduce_nand_out;

  end reduce_nand;

  -- Fold the input bits in index order using the declared initial accumulator.

  function reduce_nor (
    -- Vector to fold in index order.
    reduce_nor_in : std_logic_vector
  ) return std_logic is

    -- Accumulate one input bit per iteration.
    variable reduce_nor_out : std_logic := '0';

  begin

    for i in reduce_nor_in'range loop

      reduce_nor_out := reduce_nor_out or reduce_nor_in(i);

    end loop;

    return not reduce_nor_out;

  end reduce_nor;

  -- Fold the input bits in index order using the declared initial accumulator.

  function reduce_or (
    -- Vector to fold in index order.
    reduce_or_in : std_logic_vector
  ) return std_logic is

    -- Accumulate one input bit per iteration.
    variable reduce_or_out : std_logic := '0';

  begin

    for i in reduce_or_in'range loop

      reduce_or_out := reduce_or_out or reduce_or_in(i);

    end loop;

    return reduce_or_out;

  end reduce_or;

  -- Fold the input bits in index order using the declared initial accumulator.

  function reduce_xor (
    -- Vector to fold in index order.
    reduce_xor_in : std_logic_vector
  ) return std_logic is

    -- Accumulate one input bit per iteration.
    variable reduce_xor_out : std_logic := '0';

  begin

    for i in reduce_xor_in'range loop

      reduce_xor_out := reduce_xor_out xor reduce_xor_in(i);

    end loop;

    return reduce_xor_out;

  end reduce_xor;

  -- Choose between the integer alternatives using the selection input.

  function ternary (
    -- Operands and selection inputs.
    a : integer;
    b : integer;
    selection : integer
  ) return integer is
  begin

    if selection > 0 then
      return a;
    else
      return b;
    end if;

  end function ternary;

end vhdl_pkg;
