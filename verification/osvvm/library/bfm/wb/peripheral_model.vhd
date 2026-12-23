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
--              WishBone B4 Bus Interface                                     --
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
  use work.peripheral_wb_pkg.all;

-- Provide the Wishbone reference model interface and coverage bins.
package peripheral_osvvm_model_pkg is

  -- Match the interface of the osvvm model entity.
  component peripheral_osvvm_model is
    generic (
      -- Set the number of addressable memory words.
      MEM_DEPTH : positive := 64
    );
    port (
      -- Wishbone clock, active-high reset and cycle controls.
      wb_clk_i : in    std_logic;
      wb_rst_i : in    std_logic;

      -- Supply the address, byte lanes and cycle controls.
      wb_adr_i : in    std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      wb_dat_i : in    std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      wb_sel_i : in    std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
      wb_we_i  : in    std_logic;
      wb_cyc_i : in    std_logic;
      wb_stb_i : in    std_logic;
      wb_cti_i : in    std_logic_vector(2 downto 0);
      wb_bte_i : in    std_logic_vector(1 downto 0);

      -- Return read data and cycle termination status.
      wb_dat_o : out   std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      wb_ack_o : out   std_logic;
      wb_err_o : out   std_logic;
      wb_rty_o : out   std_logic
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
  use work.peripheral_wb_pkg.all;

-- Model Wishbone termination and read data for comparison with the test target.

entity peripheral_osvvm_model is
  generic (
    -- Set the number of addressable memory words.
    MEM_DEPTH : positive := 64
  );
  port (
    -- Wishbone clock, active-high reset and cycle controls.
    wb_clk_i : in    std_logic;
    wb_rst_i : in    std_logic;

    -- Supply the address, byte lanes and cycle controls.
    wb_adr_i : in    std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
    wb_dat_i : in    std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    wb_sel_i : in    std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
    wb_we_i  : in    std_logic;
    wb_cyc_i : in    std_logic;
    wb_stb_i : in    std_logic;
    wb_cti_i : in    std_logic_vector(2 downto 0);
    wb_bte_i : in    std_logic_vector(1 downto 0);

    -- Return read data and cycle termination status.
    wb_dat_o : out   std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    wb_ack_o : out   std_logic;
    wb_err_o : out   std_logic;
    wb_rty_o : out   std_logic
  );
end entity peripheral_osvvm_model;

-- Implement word storage and the Wishbone response handshake.

architecture behavioral of peripheral_osvvm_model is

  -- Store one data word at each addressable memory index.

  type mem_t is array (0 to MEM_DEPTH - 1) of std_logic_vector(WB_DATA_WIDTH - 1 downto 0);

  -- Word storage and registered transfer state.
  signal memory  : mem_t                                        := (others => (others => '0'));
  signal dat_o_q : std_logic_vector(WB_DATA_WIDTH - 1 downto 0) := (others => '0');
  signal ack_o_q : std_logic                                    := '0';
  signal err_o_q : std_logic                                    := '0';

begin

  wb_dat_o <= dat_o_q;
  wb_ack_o <= ack_o_q;
  wb_err_o <= err_o_q;
  wb_rty_o <= '0';

  -- Complete Wishbone transactions on rising edges with asynchronous active-high reset.
  p_wb_transfer : process (wb_clk_i, wb_rst_i)

    -- Decode the memory index and prepare the selected data lanes.
    variable idx      : integer range 0 to MEM_DEPTH - 1;
    variable addr_oob : boolean;
    variable word_v   : std_logic_vector(WB_DATA_WIDTH - 1 downto 0);

  begin

    if wb_rst_i = '1' then
      memory  <= (others => (others => '0'));
      dat_o_q <= (others => '0');
      ack_o_q <= '0';
      err_o_q <= '0';
    elsif rising_edge(wb_clk_i) then
      ack_o_q <= '0';
      err_o_q <= '0';
      if wb_cyc_i = '1' and wb_stb_i = '1' and ack_o_q = '0' and err_o_q = '0' then
        addr_oob := (wb_adr_i(WB_ADDR_WIDTH - 1 downto 8) /= x"000000");
        idx      := to_integer(unsigned(wb_adr_i(7 downto 2)));
        if addr_oob then
          err_o_q <= '1';
          dat_o_q <= (others => '0');
        else
          ack_o_q <= '1';
          if wb_we_i = '1' then
            word_v := memory(idx);

            for b in 0 to WB_SEL_WIDTH - 1 loop

              if wb_sel_i(b) = '1' then
                word_v(8 * b + 7 downto 8 * b) := wb_dat_i(8 * b + 7 downto 8 * b);
              end if;

            end loop;

            memory(idx) <= word_v;
          else
            dat_o_q <= memory(idx);
          end if;
        end if;
      end if;
    end if;

  end process p_wb_transfer;

end architecture behavioral;
