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
--              Peripheral-NoC for MPSoC                                      --
--              Network on Chip for MPSoC                                     --
--              APB4 Bus Interface                                            --
--                                                                            --
--------------------------------------------------------------------------------
-- Copyright (c) 2018-2026 by the author(s)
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

entity peripheral_noc_apb4_vhdl is
  port (
    -- Common and peripheral signals
    pclk                      : in  std_logic;
    presetn                   : in  std_logic;
    irq                       : out std_logic;

    -- APB4 slave interface
    s_apb4_psel               : in  std_logic;
    s_apb4_penable            : in  std_logic;
    s_apb4_paddr              : in  std_logic_vector(31 downto 0);
    s_apb4_pwrite             : in  std_logic;
    s_apb4_pprot              : in  std_logic_vector(2 downto 0);
    s_apb4_pwdata             : in  std_logic_vector(31 downto 0);
    s_apb4_pstrb              : in  std_logic_vector(3 downto 0);
    s_apb4_prdata             : out std_logic_vector(31 downto 0);
    s_apb4_pready             : out std_logic;
    s_apb4_pslverr            : out std_logic
  );
end entity peripheral_noc_apb4_vhdl;

architecture rtl of peripheral_noc_apb4_vhdl is
begin

  u_peripheral : entity work.peripheral_noc_apb4
    port map (
      pclk                      => pclk,
      presetn                   => presetn,
      irq                       => irq,
      psel                      => s_apb4_psel,
      penable                   => s_apb4_penable,
      paddr                     => s_apb4_paddr,
      pwrite                    => s_apb4_pwrite,
      pprot                     => s_apb4_pprot,
      pwdata                    => s_apb4_pwdata,
      pstrb                     => s_apb4_pstrb,
      prdata                    => s_apb4_prdata,
      pready                    => s_apb4_pready,
      pslverr                   => s_apb4_pslverr
    );

end architecture rtl;
