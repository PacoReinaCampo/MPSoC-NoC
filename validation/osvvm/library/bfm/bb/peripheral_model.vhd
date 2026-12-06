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
--              Osvvm BFM Model Package & Reference                           --
--              openMSP430 BackBone Bus Interface                             --
--                                                                            --
--------------------------------------------------------------------------------
-- Copyright (c) 2022-2025 by the author(s)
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
use work.peripheral_bb_pkg.all;

package peripheral_osvvm_model_pkg is

  component peripheral_osvvm_model is
    generic (
    BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR
    );
    port (
    mclk     : in  std_logic;
    puc_rst  : in  std_logic;

    per_addr : in  std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
    per_din  : in  std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    per_en   : in  std_logic;
    per_we   : in  std_logic_vector(BB_WE_WIDTH - 1 downto 0);

    per_dout : out std_logic_vector(BB_DATA_WIDTH - 1 downto 0)
    );
  end component peripheral_osvvm_model;

  constant COV_BIN_FULL_WRITE : natural := 0;
  constant COV_BIN_PART_WRITE : natural := 1;
  constant COV_BIN_READBACK   : natural := 2;
  constant COV_BIN_CORNER     : natural := 3;

  subtype bus_cov_bins_t is CovBinType(0 to 3);

  function init_bus_cov return bus_cov_bins_t;
  procedure mark_bus_bin(
    variable bins : inout bus_cov_bins_t;
    constant idx  : in natural
  );
  function all_bus_bins_covered(bins : bus_cov_bins_t) return boolean;

end package peripheral_osvvm_model_pkg;

package body peripheral_osvvm_model_pkg is
  function init_bus_cov return bus_cov_bins_t is
    variable res : bus_cov_bins_t;
  begin
    for i in res'range loop
      res(i) := (
        BinVal  => (1 => (i, i)),
        Action  => COV_COUNT,
        Count   => 0,
        AtLeast => 1,
        Weight  => 1
      );
    end loop;
    return res;
  end function;

  procedure mark_bus_bin(
    variable bins : inout bus_cov_bins_t;
    constant idx  : in natural
  ) is
  begin
    bins(idx).Count := bins(idx).Count + 1;
  end procedure;

  function all_bus_bins_covered(bins : bus_cov_bins_t) return boolean is
  begin
    for i in bins'range loop
      if bins(i).Count < bins(i).AtLeast then
        return false;
      end if;
    end loop;
    return true;
  end function;
end package body peripheral_osvvm_model_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.peripheral_bb_pkg.all;

entity peripheral_osvvm_model is
  generic (
    BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR
  );
  port (
    mclk     : in  std_logic;
    puc_rst  : in  std_logic;

    per_addr : in  std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
    per_din  : in  std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    per_en   : in  std_logic;
    per_we   : in  std_logic_vector(BB_WE_WIDTH - 1 downto 0);

    per_dout : out std_logic_vector(BB_DATA_WIDTH - 1 downto 0)
  );
end entity peripheral_osvvm_model;

architecture behavioral of peripheral_osvvm_model is
  -- openMSP430 template_periph_16b: 4 x 16-bit registers (CNTRL1..CNTRL4)
  signal reg_sel  : std_logic;
  signal reg_wr   : std_logic_vector(1 downto 0);
  signal reg_rd   : std_logic;
  signal cntrl1   : std_logic_vector(15 downto 0) := (others => '0');
  signal cntrl2   : std_logic_vector(15 downto 0) := (others => '0');
  signal cntrl3   : std_logic_vector(15 downto 0) := (others => '0');
  signal cntrl4   : std_logic_vector(15 downto 0) := (others => '0');
begin
  reg_sel <= '1' when (per_en = '1' and per_addr(13 downto 2) = BASE_ADDR(14 downto 3)) else '0';
  reg_wr  <= per_we when reg_sel = '1' else "00";
  reg_rd  <= '1' when (reg_sel = '1' and per_we = "00") else '0';

  process (mclk, puc_rst)
  begin
    if puc_rst = '1' then
      cntrl1 <= (others => '0');
      cntrl2 <= (others => '0');
      cntrl3 <= (others => '0');
      cntrl4 <= (others => '0');
    elsif rising_edge(mclk) then
      if reg_sel = '1' then
        case per_addr(1 downto 0) is
          when BB_CNTRL1 =>
            if reg_wr(0) = '1' then cntrl1(7 downto 0)  <= per_din(7 downto 0);  end if;
            if reg_wr(1) = '1' then cntrl1(15 downto 8) <= per_din(15 downto 8); end if;
          when BB_CNTRL2 =>
            if reg_wr(0) = '1' then cntrl2(7 downto 0)  <= per_din(7 downto 0);  end if;
            if reg_wr(1) = '1' then cntrl2(15 downto 8) <= per_din(15 downto 8); end if;
          when BB_CNTRL3 =>
            if reg_wr(0) = '1' then cntrl3(7 downto 0)  <= per_din(7 downto 0);  end if;
            if reg_wr(1) = '1' then cntrl3(15 downto 8) <= per_din(15 downto 8); end if;
          when others =>
            if reg_wr(0) = '1' then cntrl4(7 downto 0)  <= per_din(7 downto 0);  end if;
            if reg_wr(1) = '1' then cntrl4(15 downto 8) <= per_din(15 downto 8); end if;
        end case;
      end if;
    end if;
  end process;

  -- openMSP430 OR-bus combinational read mux (drives 0x0000 when unselected or during write)
  process (reg_rd, per_addr, cntrl1, cntrl2, cntrl3, cntrl4)
  begin
    if reg_rd = '1' then
      case per_addr(1 downto 0) is
        when BB_CNTRL1 => per_dout <= cntrl1;
        when BB_CNTRL2 => per_dout <= cntrl2;
        when BB_CNTRL3 => per_dout <= cntrl3;
        when others    => per_dout <= cntrl4;
      end case;
    else
      per_dout <= (others => '0');
    end if;
  end process;
end architecture behavioral;
