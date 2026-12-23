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
--              Bus Functional Model                                          --
--              AMBA4 APB4 Bus Interface                                      --
--                                                                            --
--------------------------------------------------------------------------------
-- Copyright (c) 2017-2025 by the author(s)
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

-- Share APB4 bus widths and protocol encodings.
package peripheral_apb4_pkg is

  -- Protocol field widths and transfer encodings.
  constant PADDR_SIZE : integer := 32;
  constant PDATA_SIZE : integer := 32;
  constant PSTRB_SIZE : integer := PDATA_SIZE / 8;

  -- PPROT
  -- APB protection attribute values.
  constant PPROT_NORMAL     : std_logic_vector(2 downto 0) := "000";
  constant PPROT_PRIVILEGED : std_logic_vector(2 downto 0) := "001";
  constant PPROT_NONSECURE  : std_logic_vector(2 downto 0) := "010";
  constant PPROT_INSTR      : std_logic_vector(2 downto 0) := "100";

  -- PSLVERR
  -- APB slave response encodings.
  constant PSLVERR_OKAY  : std_logic := '0';
  constant PSLVERR_ERROR : std_logic := '1';

  -- Address Test
  constant APB_ADDRESS_TEST : std_logic_vector(31 downto 0) := x"0000000F";

end package peripheral_apb4_pkg;
