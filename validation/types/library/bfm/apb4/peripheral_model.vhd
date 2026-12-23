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
--              AMBA4 APB4 Bus Interface                                      --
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
  use work.peripheral_apb4_pkg.all;

-- Provide the APB4 reference model interface and typed transaction vectors.
package peripheral_types_model_pkg is

  -- Match the interface of the types model entity.
  component peripheral_types_model is
    generic (
      -- Set the number of addressable memory words.
      MEM_DEPTH : positive := 64
    );
    port (
      -- APB clock, active-low reset and transfer controls.
      pclk    : in    std_logic;
      presetn : in    std_logic;

      -- APB address, protection, controls and byte enables.
      paddr   : in    std_logic_vector(PADDR_SIZE - 1 downto 0);
      pprot   : in    std_logic_vector(2 downto 0);
      psel    : in    std_logic;
      penable : in    std_logic;
      pwrite  : in    std_logic;
      pwdata  : in    std_logic_vector(PDATA_SIZE - 1 downto 0);
      pstrb   : in    std_logic_vector(PSTRB_SIZE - 1 downto 0);

      -- Complete the access with read data and error status.
      pready  : out   std_logic;
      prdata  : out   std_logic_vector(PDATA_SIZE - 1 downto 0);
      pslverr : out   std_logic
    );
  end component peripheral_types_model;

  -- Pair each bus request with its expected response.

  type bus_tx_t is record
    -- Request controls and expected completion values.
    is_write : boolean;
    addr     : std_logic_vector(PADDR_SIZE - 1 downto 0);
    strb     : std_logic_vector(PSTRB_SIZE - 1 downto 0);
    wdata    : std_logic_vector(PDATA_SIZE - 1 downto 0);
    exp_data : std_logic_vector(PDATA_SIZE - 1 downto 0);
    exp_err  : std_logic;
  end record;

  -- Preserve transaction order across writes and readback checks.

  type bus_cases_t is array (natural range <>) of bus_tx_t;

  -- Exercise write, readback and protocol-specific corner cases in sequence.
  constant BUS_TEST_VECTOR : bus_cases_t(0 to 6) := ((true,  x"00000004", "1111", x"12345678", x"00000000", PSLVERR_OKAY), (true,  x"00000008", "1111", x"96A55A69", x"00000000", PSLVERR_OKAY), (false, x"00000004", "0000", x"00000000", x"12345678", PSLVERR_OKAY), (true,  x"00000004", "0101", x"00AA00BB", x"00000000", PSLVERR_OKAY), (false, x"00000004", "0000", x"00000000", x"12AA56BB", PSLVERR_OKAY), (false, x"00000008", "0000", x"00000000", x"96A55A69", PSLVERR_OKAY), (false, x"00000400", "0000", x"00000000", x"00000000", PSLVERR_ERROR));

end package peripheral_types_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_apb4_pkg.all;

-- Provide the reference response for APB4 bus transactions.

entity peripheral_types_model is
  generic (
    -- Set the number of addressable memory words.
    MEM_DEPTH : positive := 64
  );
  port (
    -- APB clock, active-low reset and transfer controls.
    pclk    : in    std_logic;
    presetn : in    std_logic;

    -- APB address, protection, controls and byte enables.
    paddr   : in    std_logic_vector(PADDR_SIZE - 1 downto 0);
    pprot   : in    std_logic_vector(2 downto 0);
    psel    : in    std_logic;
    penable : in    std_logic;
    pwrite  : in    std_logic;
    pwdata  : in    std_logic_vector(PDATA_SIZE - 1 downto 0);
    pstrb   : in    std_logic_vector(PSTRB_SIZE - 1 downto 0);

    -- Complete the access with read data and error status.
    pready  : out   std_logic;
    prdata  : out   std_logic_vector(PDATA_SIZE - 1 downto 0);
    pslverr : out   std_logic
  );
end entity peripheral_types_model;

-- Implement word storage and the APB4 response handshake.

architecture behavioral of peripheral_types_model is

  -- Store one data word at each addressable memory index.

  type mem_t is array (0 to MEM_DEPTH - 1) of std_logic_vector(PDATA_SIZE - 1 downto 0);

  -- Word storage and registered transfer state.
  signal memory    : mem_t                                     := (others => (others => '0'));
  signal pready_q  : std_logic                                 := '0';
  signal prdata_q  : std_logic_vector(PDATA_SIZE - 1 downto 0) := (others => '0');
  signal pslverr_q : std_logic                                 := PSLVERR_OKAY;

begin

  pready  <= pready_q;
  prdata  <= prdata_q;
  pslverr <= pslverr_q;

  -- Prepare the APB response in setup and commit writes in access. Reset is asynchronous and active low.
  p_apb_access : process (pclk, presetn)

    -- Decode the memory index and prepare the selected data lanes.
    variable idx      : integer range 0 to MEM_DEPTH - 1;
    variable addr_oob : boolean;
    variable word_v   : std_logic_vector(PDATA_SIZE - 1 downto 0);

  begin

    if presetn = '0' then
      memory    <= (others => (others => '0'));
      pready_q  <= '0';
      prdata_q  <= (others => '0');
      pslverr_q <= PSLVERR_OKAY;
    elsif rising_edge(pclk) then
      addr_oob := (paddr(PADDR_SIZE - 1 downto 8) /= x"000000");
      idx      := to_integer(unsigned(paddr(7 downto 2)));
      if psel = '1' and penable = '0' then
        -- APB4 SETUP phase
        pready_q <= '1';
        if addr_oob then
          pslverr_q <= PSLVERR_ERROR;
          if pwrite = '0' then
            prdata_q <= (others => '0');
          end if;
        else
          pslverr_q <= PSLVERR_OKAY;
          if pwrite = '0' then
            prdata_q <= memory(idx);
          end if;
        end if;
      elsif psel = '1' and penable = '1' and pready_q = '1' then
        -- APB4 ACCESS phase
        if pwrite = '1' and not addr_oob then
          word_v := memory(idx);

          for b in 0 to PSTRB_SIZE - 1 loop

            if pstrb(b) = '1' then
              word_v(8 * b + 7 downto 8 * b) := pwdata(8 * b + 7 downto 8 * b);
            end if;

          end loop;

          memory(idx) <= word_v;
        end if;
        pready_q  <= '0';
        pslverr_q <= PSLVERR_OKAY;
      else
        pready_q  <= '0';
        pslverr_q <= PSLVERR_OKAY;
      end if;
    end if;

  end process p_apb_access;

end architecture behavioral;
