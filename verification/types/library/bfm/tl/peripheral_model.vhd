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
--              TileLink TL-UL Bus Interface                                  --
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
  use work.peripheral_tl_pkg.all;

-- Provide the TileLink reference model interface and typed transaction vectors.
package peripheral_types_model_pkg is

  -- Match the interface of the types model entity.
  component peripheral_types_model is
    generic (
      -- Set the number of addressable memory words.
      MEM_DEPTH : positive := 64
    );
    port (
      -- TileLink clock, active-low reset and request controls.
      clk   : in    std_logic;
      rst_n : in    std_logic;

      -- Channel A (Master -> Slave)
      a_valid   : in    std_logic;
      a_ready   : out   std_logic;
      a_opcode  : in    std_logic_vector(2 downto 0);
      a_param   : in    std_logic_vector(2 downto 0);
      a_size    : in    std_logic_vector(TL_SIZE_WIDTH - 1 downto 0);
      a_source  : in    std_logic_vector(TL_SOURCE_WIDTH - 1 downto 0);
      a_address : in    std_logic_vector(TL_ADDR_WIDTH - 1 downto 0);
      a_mask    : in    std_logic_vector(TL_MASK_WIDTH - 1 downto 0);
      a_data    : in    std_logic_vector(TL_DATA_WIDTH - 1 downto 0);
      a_corrupt : in    std_logic;

      -- Channel D (Slave -> Master)
      d_valid   : out   std_logic;
      d_ready   : in    std_logic;
      d_opcode  : out   std_logic_vector(2 downto 0);
      d_param   : out   std_logic_vector(1 downto 0);
      d_size    : out   std_logic_vector(TL_SIZE_WIDTH - 1 downto 0);
      d_source  : out   std_logic_vector(TL_SOURCE_WIDTH - 1 downto 0);
      d_sink    : out   std_logic;
      d_denied  : out   std_logic;
      d_data    : out   std_logic_vector(TL_DATA_WIDTH - 1 downto 0);
      d_corrupt : out   std_logic
    );
  end component peripheral_types_model;

  -- Pair each bus request with its expected response.

  type bus_tx_t is record
    -- TileLink request fields and response expectations.
    opcode     : std_logic_vector(2 downto 0);
    source     : std_logic_vector(TL_SOURCE_WIDTH - 1 downto 0);
    addr       : std_logic_vector(TL_ADDR_WIDTH - 1 downto 0);
    mask       : std_logic_vector(TL_MASK_WIDTH - 1 downto 0);
    data       : std_logic_vector(TL_DATA_WIDTH - 1 downto 0);
    exp_data   : std_logic_vector(TL_DATA_WIDTH - 1 downto 0);
    exp_denied : std_logic;
    d_stall    : natural;
  end record;

  -- Preserve transaction order across writes and readback checks.

  type bus_cases_t is array (natural range <>) of bus_tx_t;

  -- Exercise write, readback and protocol-specific corner cases in sequence.
  constant BUS_TEST_VECTOR : bus_cases_t(0 to 6) := ((OPCODE_TL_A_PUT_FULL_DATA,    x"1", x"00000004", "1111", x"12345678", x"00000000", '0', 0), (OPCODE_TL_A_PUT_FULL_DATA,    x"2", x"00000008", "1111", x"96A55A69", x"00000000", '0', 0), (OPCODE_TL_A_GET,              x"3", x"00000004", "1111", x"00000000", x"12345678", '0', 0), (OPCODE_TL_A_GET,              x"4", x"00000008", "1111", x"00000000", x"96A55A69", '0', 2), (OPCODE_TL_A_PUT_PARTIAL_DATA, x"5", x"00000004", "1010", x"AA00BB00", x"00000000", '0', 0), (OPCODE_TL_A_GET,              x"6", x"00000004", "1111", x"00000000", x"AA34BB78", '0', 0), (OPCODE_TL_A_GET,              x"7", x"00000400", "1111", x"00000000", x"00000000", '1', 0));

end package peripheral_types_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_tl_pkg.all;

-- Provide the reference response for TileLink bus transactions.

entity peripheral_types_model is
  generic (
    -- Set the number of addressable memory words.
    MEM_DEPTH : positive := 64
  );
  port (
    -- TileLink clock, active-low reset and request controls.
    clk   : in    std_logic;
    rst_n : in    std_logic;

    -- Channel A (Master -> Slave)
    a_valid   : in    std_logic;
    a_ready   : out   std_logic;
    a_opcode  : in    std_logic_vector(2 downto 0);
    a_param   : in    std_logic_vector(2 downto 0);
    a_size    : in    std_logic_vector(TL_SIZE_WIDTH - 1 downto 0);
    a_source  : in    std_logic_vector(TL_SOURCE_WIDTH - 1 downto 0);
    a_address : in    std_logic_vector(TL_ADDR_WIDTH - 1 downto 0);
    a_mask    : in    std_logic_vector(TL_MASK_WIDTH - 1 downto 0);
    a_data    : in    std_logic_vector(TL_DATA_WIDTH - 1 downto 0);
    a_corrupt : in    std_logic;

    -- Channel D (Slave -> Master)
    d_valid   : out   std_logic;
    d_ready   : in    std_logic;
    d_opcode  : out   std_logic_vector(2 downto 0);
    d_param   : out   std_logic_vector(1 downto 0);
    d_size    : out   std_logic_vector(TL_SIZE_WIDTH - 1 downto 0);
    d_source  : out   std_logic_vector(TL_SOURCE_WIDTH - 1 downto 0);
    d_sink    : out   std_logic;
    d_denied  : out   std_logic;
    d_data    : out   std_logic_vector(TL_DATA_WIDTH - 1 downto 0);
    d_corrupt : out   std_logic
  );
end entity peripheral_types_model;

-- Implement word storage and the TileLink response handshake.

architecture behavioral of peripheral_types_model is

  -- Store one data word at each addressable memory index.

  type mem_t is array (0 to MEM_DEPTH - 1) of std_logic_vector(TL_DATA_WIDTH - 1 downto 0);

  -- Word storage and registered transfer state.
  signal memory      : mem_t                                          := (others => (others => '0'));
  signal d_valid_q   : std_logic                                      := '0';
  signal d_opcode_q  : std_logic_vector(2 downto 0)                   := OPCODE_TL_D_ACCESS_ACK;
  signal d_param_q   : std_logic_vector(1 downto 0)                   := "00";
  signal d_size_q    : std_logic_vector(TL_SIZE_WIDTH - 1 downto 0)   := (others => '0');
  signal d_source_q  : std_logic_vector(TL_SOURCE_WIDTH - 1 downto 0) := (others => '0');
  signal d_sink_q    : std_logic                                      := '0';
  signal d_denied_q  : std_logic                                      := '0';
  signal d_data_q    : std_logic_vector(TL_DATA_WIDTH - 1 downto 0)   := (others => '0');
  signal d_corrupt_q : std_logic                                      := '0';
  signal a_ready_i   : std_logic;

begin

  a_ready_i <= not d_valid_q;
  a_ready   <= a_ready_i;
  d_valid   <= d_valid_q;
  d_opcode  <= d_opcode_q;
  d_param   <= d_param_q;
  d_size    <= d_size_q;
  d_source  <= d_source_q;
  d_sink    <= d_sink_q;
  d_denied  <= d_denied_q;
  d_data    <= d_data_q;
  d_corrupt <= d_corrupt_q;

  -- Accept TileLink requests and retain responses until ready. Reset is asynchronous and active low.
  p_tl_response : process (clk, rst_n)

    -- Decode the memory index and prepare the selected data lanes.
    variable idx      : integer range 0 to MEM_DEPTH - 1;
    variable addr_oob : boolean;
    variable word_v   : std_logic_vector(TL_DATA_WIDTH - 1 downto 0);

  begin

    if rst_n = '0' then
      memory      <= (others => (others => '0'));
      d_valid_q   <= '0';
      d_opcode_q  <= OPCODE_TL_D_ACCESS_ACK;
      d_param_q   <= "00";
      d_size_q    <= (others => '0');
      d_source_q  <= (others => '0');
      d_sink_q    <= '0';
      d_denied_q  <= '0';
      d_data_q    <= (others => '0');
      d_corrupt_q <= '0';
    elsif rising_edge(clk) then
      if d_valid_q = '1' and d_ready = '1' then
        d_valid_q <= '0';
      end if;

      if a_valid = '1' and a_ready_i = '1' then
        addr_oob   := (a_address(TL_ADDR_WIDTH - 1 downto 8) /= x"000000");
        idx        := to_integer(unsigned(a_address(7 downto 2)));
        d_valid_q  <= '1';
        d_param_q  <= "00";
        d_size_q   <= a_size;
        d_source_q <= a_source;
        d_sink_q   <= '0';

        case a_opcode is

          when OPCODE_TL_A_PUT_FULL_DATA | OPCODE_TL_A_PUT_PARTIAL_DATA =>

            d_opcode_q  <= OPCODE_TL_D_ACCESS_ACK;
            d_data_q    <= (others => '0');
            d_corrupt_q <= '0';
            if addr_oob or a_corrupt = '1' then
              d_denied_q <= '1';
            else
              d_denied_q <= '0';
              word_v     := memory(idx);

              for b in 0 to TL_MASK_WIDTH - 1 loop

                if a_mask(b) = '1' then
                  word_v(8 * b + 7 downto 8 * b) := a_data(8 * b + 7 downto 8 * b);
                end if;

              end loop;

              memory(idx) <= word_v;
            end if;

          when OPCODE_TL_A_GET =>

            d_opcode_q <= OPCODE_TL_D_ACCESS_ACK_DATA;
            if addr_oob then
              d_denied_q  <= '1';
              d_corrupt_q <= '1';
              d_data_q    <= (others => '0');
            else
              d_denied_q  <= '0';
              d_corrupt_q <= '0';
              d_data_q    <= memory(idx);
            end if;

          when others =>

            d_opcode_q  <= OPCODE_TL_D_ACCESS_ACK;
            d_denied_q  <= '1';
            d_corrupt_q <= '0';
            d_data_q    <= (others => '0');

        end case;

      end if;
    end if;

  end process p_tl_response;

end architecture behavioral;
