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
--              Procedures BFM Model Package & Reference                      --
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

package peripheral_types_model_pkg is

  component peripheral_types_model is
    generic (
    MEM_DEPTH : positive := 64
    );
    port (
    wb_clk_i : in  std_logic;
    wb_rst_i : in  std_logic;

    wb_adr_i : in  std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
    wb_dat_i : in  std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    wb_sel_i : in  std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
    wb_we_i  : in  std_logic;
    wb_cyc_i : in  std_logic;
    wb_stb_i : in  std_logic;
    wb_cti_i : in  std_logic_vector(2 downto 0);
    wb_bte_i : in  std_logic_vector(1 downto 0);

    wb_dat_o : out std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    wb_ack_o : out std_logic;
    wb_err_o : out std_logic;
    wb_rty_o : out std_logic
    );
  end component peripheral_types_model;

  procedure check_wb_resp(
    constant label_s    : in string;
    constant dut_ack    : in std_logic;
    constant ref_ack    : in std_logic;
    constant exp_ack    : in std_logic;
    constant dut_err    : in std_logic;
    constant ref_err    : in std_logic;
    constant exp_err    : in std_logic;
    constant check_data : in boolean;
    constant dut_data   : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    constant ref_data   : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    constant exp_data   : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0)
  );

end package peripheral_types_model_pkg;

package body peripheral_types_model_pkg is
  procedure check_wb_resp(
    constant label_s    : in string;
    constant dut_ack    : in std_logic;
    constant ref_ack    : in std_logic;
    constant exp_ack    : in std_logic;
    constant dut_err    : in std_logic;
    constant ref_err    : in std_logic;
    constant exp_err    : in std_logic;
    constant check_data : in boolean;
    constant dut_data   : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    constant ref_data   : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    constant exp_data   : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0)
  ) is
  begin
    assert dut_ack = exp_ack and ref_ack = exp_ack
      report "WB ack_o mismatch in " & label_s severity failure;
    assert dut_err = exp_err and ref_err = exp_err
      report "WB err_o mismatch in " & label_s severity failure;
    if check_data and exp_err = '0' then
      assert dut_data = exp_data and ref_data = exp_data
        report "WB dat_o mismatch in " & label_s &
               " dut=" & to_hstring(dut_data) & " exp=" & to_hstring(exp_data)
        severity failure;
    end if;
  end procedure;
end package body peripheral_types_model_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.peripheral_wb_pkg.all;

entity peripheral_types_model is
  generic (
    MEM_DEPTH : positive := 64
  );
  port (
    wb_clk_i : in  std_logic;
    wb_rst_i : in  std_logic;

    wb_adr_i : in  std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
    wb_dat_i : in  std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    wb_sel_i : in  std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
    wb_we_i  : in  std_logic;
    wb_cyc_i : in  std_logic;
    wb_stb_i : in  std_logic;
    wb_cti_i : in  std_logic_vector(2 downto 0);
    wb_bte_i : in  std_logic_vector(1 downto 0);

    wb_dat_o : out std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    wb_ack_o : out std_logic;
    wb_err_o : out std_logic;
    wb_rty_o : out std_logic
  );
end entity peripheral_types_model;

architecture behavioral of peripheral_types_model is
  type mem_t is array (0 to MEM_DEPTH - 1) of std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
  signal memory   : mem_t := (others => (others => '0'));
  signal dat_o_q  : std_logic_vector(WB_DATA_WIDTH - 1 downto 0) := (others => '0');
  signal ack_o_q  : std_logic := '0';
  signal err_o_q  : std_logic := '0';
begin
  wb_dat_o <= dat_o_q;
  wb_ack_o <= ack_o_q;
  wb_err_o <= err_o_q;
  wb_rty_o <= '0';

  process (wb_clk_i, wb_rst_i)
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
  end process;
end architecture behavioral;
