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
--              openMSP430 BackBone Bus Interface                             --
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

-- Share BB bus widths and protocol encodings.
package peripheral_bb_pkg is

  -- openMSP430 BackBone 16-bit peripheral bus parameters (template_periph_16b)
  constant BB_ADDR_WIDTH : integer                       := 14;
  constant BB_DATA_WIDTH : integer                       := 16;
  constant BB_WE_WIDTH   : integer                       := 2;
  constant BB_BASE_ADDR  : std_logic_vector(14 downto 0) := "000000110010000";         -- Byte address 15'h0190
  constant BB_BASE_WORD  : std_logic_vector(13 downto 0) := BB_BASE_ADDR(14 downto 1); -- Word address 14'h00C8
  constant BB_DEC_WD     : integer                       := 3;

  -- Register word offsets (0..3 -> byte offsets 0x0, 0x2, 0x4, 0x6)
  constant BB_CNTRL1 : std_logic_vector(1 downto 0) := "00";
  constant BB_CNTRL2 : std_logic_vector(1 downto 0) := "01";
  constant BB_CNTRL3 : std_logic_vector(1 downto 0) := "10";
  constant BB_CNTRL4 : std_logic_vector(1 downto 0) := "11";

end package peripheral_bb_pkg;
