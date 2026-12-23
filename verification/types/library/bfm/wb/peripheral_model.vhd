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
--              Types BFM Model Package & Reference                           --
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
  use work.peripheral_wb_pkg.all;

-- Provide the Wishbone reference model interface and typed transaction vectors.
package peripheral_types_model_pkg is

  -- Match the interface of the types model entity.
  component peripheral_types_model is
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
  end component peripheral_types_model;

  -- Pair each bus request with its expected response.

  type bus_tx_t is record
    -- Request controls and expected completion values.
    is_write : boolean;
    addr     : std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
    sel      : std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
    wdata    : std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    exp_data : std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    exp_err  : std_logic;
  end record;

  -- Preserve transaction order across writes and readback checks.

  type bus_cases_t is array (natural range <>) of bus_tx_t;

  -- Exercise write, readback and protocol-specific corner cases in sequence.
  constant BUS_TEST_VECTOR : bus_cases_t(0 to 6) := ((true,  x"00000004", "1111", x"12345678", x"00000000", '0'), (true,  x"00000008", "1111", x"96A55A69", x"00000000", '0'), (false, x"00000004", "1111", x"00000000", x"12345678", '0'), (true,  x"00000004", "0101", x"00AA00BB", x"00000000", '0'), (false, x"00000004", "1111", x"00000000", x"12AA56BB", '0'), (false, x"00000008", "1111", x"00000000", x"96A55A69", '0'), (false, x"00000400", "1111", x"00000000", x"00000000", '1'));

end package peripheral_types_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_wb_pkg.all;

-- Model Wishbone termination and read data for comparison with the test target.

entity peripheral_types_model is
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
end entity peripheral_types_model;

-- Implement word storage and the Wishbone response handshake.

architecture behavioral of peripheral_types_model is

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
