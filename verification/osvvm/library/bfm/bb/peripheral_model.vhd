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

-- Provide the BB reference model interface and coverage bins.
package peripheral_osvvm_model_pkg is

  -- Match the interface of the osvvm model entity.
  component peripheral_osvvm_model is
    generic (
      -- Set the base address for register decoding.
      BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR
    );
    port (
      -- Peripheral clock, active-high reset and register interface.
      mclk    : in    std_logic;
      puc_rst : in    std_logic;

      -- Select a register and drive its byte write enables and data.
      per_addr : in    std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
      per_din  : in    std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
      per_en   : in    std_logic;
      per_we   : in    std_logic_vector(BB_WE_WIDTH - 1 downto 0);

      -- Read response on the shared peripheral bus.
      per_dout : out   std_logic_vector(BB_DATA_WIDTH - 1 downto 0)
    );
  end component peripheral_osvvm_model;

  -- Index coverage for writes, readback and corner cases.
  constant COV_BIN_FULL_WRITE : natural := 0;
  constant COV_BIN_PART_WRITE : natural := 1;
  constant COV_BIN_READBACK   : natural := 2;
  constant COV_BIN_CORNER     : natural := 3;

  -- Index the coverage bins for the four bus transaction classes.

  subtype bus_cov_bins_t is CovBinType(0 to 3);

  -- Set up the bus coverage counters and required hit counts.

  function init_bus_cov return bus_cov_bins_t;
  -- Record a bus transaction in its coverage bin.

  procedure mark_bus_bin (
    -- Track the number of hits in each coverage interval.
    variable bins : inout bus_cov_bins_t;
    -- Select the coverage bin for this transaction.
    constant IDX : in natural
  );
  -- Check that the bus tests exercised every required transaction class.

  function all_bus_bins_covered (
    -- Inspect the coverage counters and their minimum hit counts.
    constant BINS : bus_cov_bins_t
  ) return boolean;

end package peripheral_osvvm_model_pkg;

-- Initialize and update the transaction coverage counters.

package body peripheral_osvvm_model_pkg is

  -- Set up the bus coverage counters and required hit counts.

  function init_bus_cov return bus_cov_bins_t is

    -- Construct one counter per coverage class.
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

  end function init_bus_cov;

  -- Record a bus transaction in its coverage bin.

  procedure mark_bus_bin (
    -- Track the number of hits in each coverage interval.
    variable bins : inout bus_cov_bins_t;
    -- Select the coverage bin for this transaction.
    constant IDX : in natural
  ) is
  begin

    bins(IDX).Count := bins(IDX).Count + 1;

  end procedure mark_bus_bin;

  -- Check that the bus tests exercised every required transaction class.

  function all_bus_bins_covered (
    -- Inspect the coverage counters and their minimum hit counts.
    constant BINS : bus_cov_bins_t
  ) return boolean is
  begin

    for i in BINS'range loop

      if BINS(i).Count < BINS(i).AtLeast then
        return false;
      end if;

    end loop;

    return true;

  end function all_bus_bins_covered;

end package body peripheral_osvvm_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_bb_pkg.all;

-- Provide the reference response for BB bus transactions.

entity peripheral_osvvm_model is
  generic (
    -- Set the base address for register decoding.
    BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR
  );
  port (
    -- Peripheral clock, active-high reset and register interface.
    mclk    : in    std_logic;
    puc_rst : in    std_logic;

    -- Select a register and drive its byte write enables and data.
    per_addr : in    std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
    per_din  : in    std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    per_en   : in    std_logic;
    per_we   : in    std_logic_vector(BB_WE_WIDTH - 1 downto 0);

    -- Read response on the shared peripheral bus.
    per_dout : out   std_logic_vector(BB_DATA_WIDTH - 1 downto 0)
  );
end entity peripheral_osvvm_model;

-- Model register decoding and byte writes.

architecture behavioral of peripheral_osvvm_model is

  -- openMSP430 template_periph_16b: 4 x 16-bit registers (CNTRL1..CNTRL4)
  signal reg_sel : std_logic;
  signal reg_wr  : std_logic_vector(1 downto 0);
  signal reg_rd  : std_logic;
  signal cntrl1  : std_logic_vector(15 downto 0) := (others => '0');
  signal cntrl2  : std_logic_vector(15 downto 0) := (others => '0');
  signal cntrl3  : std_logic_vector(15 downto 0) := (others => '0');
  signal cntrl4  : std_logic_vector(15 downto 0) := (others => '0');

begin

  reg_sel <= '1' when (per_en = '1' and per_addr(13 downto 2) = BASE_ADDR(14 downto 3)) else '0';
  reg_wr  <= per_we when reg_sel = '1' else "00";
  reg_rd  <= '1' when (reg_sel = '1' and per_we = "00") else '0';

  -- Clear registers on active-high reset and update enabled bytes on rising edges.
  p_control_registers : process (mclk, puc_rst)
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

            if reg_wr(0) = '1' then cntrl1(7 downto 0) <= per_din(7 downto 0);  end if;
            if reg_wr(1) = '1' then cntrl1(15 downto 8) <= per_din(15 downto 8); end if;

          when BB_CNTRL2 =>

            if reg_wr(0) = '1' then cntrl2(7 downto 0) <= per_din(7 downto 0);  end if;
            if reg_wr(1) = '1' then cntrl2(15 downto 8) <= per_din(15 downto 8); end if;

          when BB_CNTRL3 =>

            if reg_wr(0) = '1' then cntrl3(7 downto 0) <= per_din(7 downto 0);  end if;
            if reg_wr(1) = '1' then cntrl3(15 downto 8) <= per_din(15 downto 8); end if;

          when others =>

            if reg_wr(0) = '1' then cntrl4(7 downto 0) <= per_din(7 downto 0);  end if;
            if reg_wr(1) = '1' then cntrl4(15 downto 8) <= per_din(15 downto 8); end if;

        end case;

      end if;
    end if;

  end process p_control_registers;

  -- openMSP430 OR-bus combinational read mux (drives 0x0000 when unselected or during write)
  p_read_mux : process (reg_rd, per_addr, cntrl1, cntrl2, cntrl3, cntrl4)
  begin

    if reg_rd = '1' then

      case per_addr(1 downto 0) is

        when BB_CNTRL1 => per_dout <= cntrl1;

        when BB_CNTRL2 => per_dout <= cntrl2;

        when BB_CNTRL3 => per_dout <= cntrl3;

        when others => per_dout <= cntrl4;

      end case;

    else
      per_dout <= (others => '0');
    end if;

  end process p_read_mux;

end architecture behavioral;
