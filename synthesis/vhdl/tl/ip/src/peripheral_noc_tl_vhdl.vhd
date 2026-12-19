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
--              TileLink Bus Interface                                        --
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

entity peripheral_noc_tl_vhdl is
  port (
    -- Common and peripheral signals
    clk                       : in  std_logic;
    rst                       : in  std_logic;
    irq                       : out std_logic;

    -- TileLink slave interface
    s_tl_a_valid              : in  std_logic;
    s_tl_a_ready              : out std_logic;
    s_tl_a_opcode             : in  std_logic_vector(2 downto 0);
    s_tl_a_param              : in  std_logic_vector(2 downto 0);
    s_tl_a_size               : in  std_logic_vector(2 downto 0);
    s_tl_a_source             : in  std_logic_vector(3 downto 0);
    s_tl_a_address            : in  std_logic_vector(31 downto 0);
    s_tl_a_mask               : in  std_logic_vector(3 downto 0);
    s_tl_a_data               : in  std_logic_vector(31 downto 0);
    s_tl_a_corrupt            : in  std_logic;
    s_tl_d_valid              : out std_logic;
    s_tl_d_ready              : in  std_logic;
    s_tl_d_opcode             : out std_logic_vector(2 downto 0);
    s_tl_d_param              : out std_logic_vector(1 downto 0);
    s_tl_d_size               : out std_logic_vector(2 downto 0);
    s_tl_d_source             : out std_logic_vector(3 downto 0);
    s_tl_d_sink               : out std_logic;
    s_tl_d_denied             : out std_logic;
    s_tl_d_data               : out std_logic_vector(31 downto 0);
    s_tl_d_corrupt            : out std_logic
  );
end entity peripheral_noc_tl_vhdl;

architecture rtl of peripheral_noc_tl_vhdl is
begin

  u_peripheral : entity work.peripheral_noc_tl
    port map (
      clk                       => clk,
      rst                       => rst,
      irq                       => irq,
      a_valid                   => s_tl_a_valid,
      a_ready                   => s_tl_a_ready,
      a_opcode                  => s_tl_a_opcode,
      a_param                   => s_tl_a_param,
      a_size                    => s_tl_a_size,
      a_source                  => s_tl_a_source,
      a_address                 => s_tl_a_address,
      a_mask                    => s_tl_a_mask,
      a_data                    => s_tl_a_data,
      a_corrupt                 => s_tl_a_corrupt,
      d_valid                   => s_tl_d_valid,
      d_ready                   => s_tl_d_ready,
      d_opcode                  => s_tl_d_opcode,
      d_param                   => s_tl_d_param,
      d_size                    => s_tl_d_size,
      d_source                  => s_tl_d_source,
      d_sink                    => s_tl_d_sink,
      d_denied                  => s_tl_d_denied,
      d_data                    => s_tl_d_data,
      d_corrupt                 => s_tl_d_corrupt
    );

end architecture rtl;
