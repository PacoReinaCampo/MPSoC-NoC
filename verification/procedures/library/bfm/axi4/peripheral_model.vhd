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
--              AMBA4 AXI4 Bus Interface                                      --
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
  use work.peripheral_axi4_pkg.all;

-- Provide the AXI4 reference model interface and transaction checks.
package peripheral_types_model_pkg is

  -- Match the interface of the types model entity.
  component peripheral_types_model is
    generic (
      -- Set the number of addressable memory words.
      MEM_DEPTH : positive := 64
    );
    port (
      -- AXI clock, active-low reset and channel handshakes.
      aclk    : in    std_logic;
      aresetn : in    std_logic;

      -- Write Address Channel (AW)
      awid     : in    std_logic_vector(3 downto 0);
      awaddr   : in    std_logic_vector(31 downto 0);
      awlen    : in    std_logic_vector(7 downto 0);
      awsize   : in    std_logic_vector(2 downto 0);
      awburst  : in    std_logic_vector(1 downto 0);
      awlock   : in    std_logic;
      awcache  : in    std_logic_vector(3 downto 0);
      awprot   : in    std_logic_vector(2 downto 0);
      awqos    : in    std_logic_vector(3 downto 0);
      awregion : in    std_logic_vector(3 downto 0);
      awvalid  : in    std_logic;
      awready  : out   std_logic;

      -- Write Data Channel (W)
      wdata  : in    std_logic_vector(31 downto 0);
      wstrb  : in    std_logic_vector(3 downto 0);
      wlast  : in    std_logic;
      wvalid : in    std_logic;
      wready : out   std_logic;

      -- Write Response Channel (B)
      bid    : out   std_logic_vector(3 downto 0);
      bresp  : out   std_logic_vector(1 downto 0);
      bvalid : out   std_logic;
      bready : in    std_logic;

      -- Read Address Channel (AR)
      arid     : in    std_logic_vector(3 downto 0);
      araddr   : in    std_logic_vector(31 downto 0);
      arlen    : in    std_logic_vector(7 downto 0);
      arsize   : in    std_logic_vector(2 downto 0);
      arburst  : in    std_logic_vector(1 downto 0);
      arlock   : in    std_logic;
      arcache  : in    std_logic_vector(3 downto 0);
      arprot   : in    std_logic_vector(2 downto 0);
      arqos    : in    std_logic_vector(3 downto 0);
      arregion : in    std_logic_vector(3 downto 0);
      arvalid  : in    std_logic;
      arready  : out   std_logic;

      -- Read Data Channel (R)
      rid    : out   std_logic_vector(3 downto 0);
      rdata  : out   std_logic_vector(31 downto 0);
      rresp  : out   std_logic_vector(1 downto 0);
      rlast  : out   std_logic;
      rvalid : out   std_logic;
      rready : in    std_logic
    );
  end component peripheral_types_model;

  -- Check the AXI transaction ID and response from both targets.

  procedure check_axi4_resp (
    -- Supply diagnostic context and the values to compare.
    constant LABEL_S : in string;
    constant DUT_ID  : in std_logic_vector(3 downto 0);
    constant REF_ID  : in std_logic_vector(3 downto 0);
    constant EXP_ID  : in std_logic_vector(3 downto 0);
    constant DUT_RSP : in std_logic_vector(1 downto 0);
    constant REF_RSP : in std_logic_vector(1 downto 0);
    constant EXP_RSP : in std_logic_vector(1 downto 0)
  );
  -- Compare the returned AXI read data with the expected value.

  procedure check_axi4_data (
    -- Supply diagnostic context and the values to compare.
    constant LABEL_S : in string;
    constant DUT_VAL : in std_logic_vector(31 downto 0);
    constant REF_VAL : in std_logic_vector(31 downto 0);
    constant EXP_VAL : in std_logic_vector(31 downto 0)
  );

end package peripheral_types_model_pkg;

-- Compare the two bus responses against the expected result.

package body peripheral_types_model_pkg is

  -- Check the AXI transaction ID and response from both targets.

  procedure check_axi4_resp (
    -- Supply diagnostic context and the values to compare.
    constant LABEL_S : in string;
    constant DUT_ID  : in std_logic_vector(3 downto 0);
    constant REF_ID  : in std_logic_vector(3 downto 0);
    constant EXP_ID  : in std_logic_vector(3 downto 0);
    constant DUT_RSP : in std_logic_vector(1 downto 0);
    constant REF_RSP : in std_logic_vector(1 downto 0);
    constant EXP_RSP : in std_logic_vector(1 downto 0)
  ) is
  begin

    -- Verify that the response echoes the transaction ID.
    a_axi4_id : assert DUT_ID = EXP_ID and REF_ID = EXP_ID
      report "AXI4 ID mismatch in " & LABEL_S severity failure;
    -- Check transfer status before interpreting returned data.
    a_axi4_resp : assert DUT_RSP = EXP_RSP and REF_RSP = EXP_RSP
      report "AXI4 RESP mismatch in " & LABEL_S severity failure;

  end procedure check_axi4_resp;

  -- Compare the returned AXI read data with the expected value.

  procedure check_axi4_data (
    -- Supply diagnostic context and the values to compare.
    constant LABEL_S : in string;
    constant DUT_VAL : in std_logic_vector(31 downto 0);
    constant REF_VAL : in std_logic_vector(31 downto 0);
    constant EXP_VAL : in std_logic_vector(31 downto 0)
  ) is
  begin

    -- Compare both returned words with the expected readback.
    a_axi4_rdata : assert DUT_VAL = EXP_VAL and REF_VAL = EXP_VAL
      report "AXI4 RDATA mismatch in " & LABEL_S &
             " dut=" & to_hstring(DUT_VAL) & " exp=" & to_hstring(EXP_VAL)
      severity failure;

  end procedure check_axi4_data;

end package body peripheral_types_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_axi4_pkg.all;

-- Provide the reference response for AXI4 bus transactions.

entity peripheral_types_model is
  generic (
    -- Set the number of addressable memory words.
    MEM_DEPTH : positive := 64
  );
  port (
    -- AXI clock, active-low reset and channel handshakes.
    aclk    : in    std_logic;
    aresetn : in    std_logic;

    -- Write Address Channel (AW)
    awid     : in    std_logic_vector(3 downto 0);
    awaddr   : in    std_logic_vector(31 downto 0);
    awlen    : in    std_logic_vector(7 downto 0);
    awsize   : in    std_logic_vector(2 downto 0);
    awburst  : in    std_logic_vector(1 downto 0);
    awlock   : in    std_logic;
    awcache  : in    std_logic_vector(3 downto 0);
    awprot   : in    std_logic_vector(2 downto 0);
    awqos    : in    std_logic_vector(3 downto 0);
    awregion : in    std_logic_vector(3 downto 0);
    awvalid  : in    std_logic;
    awready  : out   std_logic;

    -- Write Data Channel (W)
    wdata  : in    std_logic_vector(31 downto 0);
    wstrb  : in    std_logic_vector(3 downto 0);
    wlast  : in    std_logic;
    wvalid : in    std_logic;
    wready : out   std_logic;

    -- Write Response Channel (B)
    bid    : out   std_logic_vector(3 downto 0);
    bresp  : out   std_logic_vector(1 downto 0);
    bvalid : out   std_logic;
    bready : in    std_logic;

    -- Read Address Channel (AR)
    arid     : in    std_logic_vector(3 downto 0);
    araddr   : in    std_logic_vector(31 downto 0);
    arlen    : in    std_logic_vector(7 downto 0);
    arsize   : in    std_logic_vector(2 downto 0);
    arburst  : in    std_logic_vector(1 downto 0);
    arlock   : in    std_logic;
    arcache  : in    std_logic_vector(3 downto 0);
    arprot   : in    std_logic_vector(2 downto 0);
    arqos    : in    std_logic_vector(3 downto 0);
    arregion : in    std_logic_vector(3 downto 0);
    arvalid  : in    std_logic;
    arready  : out   std_logic;

    -- Read Data Channel (R)
    rid    : out   std_logic_vector(3 downto 0);
    rdata  : out   std_logic_vector(31 downto 0);
    rresp  : out   std_logic_vector(1 downto 0);
    rlast  : out   std_logic;
    rvalid : out   std_logic;
    rready : in    std_logic
  );
end entity peripheral_types_model;

-- Implement word storage and the AXI4 response handshake.

architecture behavioral of peripheral_types_model is

  -- Store one data word at each addressable memory index.

  type mem_t is array (0 to MEM_DEPTH - 1) of std_logic_vector(31 downto 0);

  -- Track the AXI write address, data and response phases.

  type wr_state_t is (STATE_W_IDLE, STATE_W_DATA, STATE_W_RESP);

  -- Separate read address acceptance from data transfer.

  type rd_state_t is (STATE_R_IDLE, STATE_R_DATA);

  -- Word storage and registered transfer state.
  signal memory : mem_t := (others => (others => '0'));

  -- Track the current write burst and retain its error state.
  signal wr_st    : wr_state_t                   := STATE_W_IDLE;
  signal wr_id    : std_logic_vector(3 downto 0) := (others => '0');
  signal wr_addr  : unsigned(31 downto 0)        := (others => '0');
  signal wr_rem   : unsigned(7 downto 0)         := (others => '0');
  signal wr_burst : std_logic_vector(1 downto 0) := AXI_BURST_TYPE_INCR;
  signal wr_err   : std_logic                    := '0';

  -- Track the outstanding read burst and its remaining beats.
  signal rd_st    : rd_state_t                   := STATE_R_IDLE;
  signal rd_id    : std_logic_vector(3 downto 0) := (others => '0');
  signal rd_addr  : unsigned(31 downto 0)        := (others => '0');
  signal rd_rem   : unsigned(7 downto 0)         := (others => '0');
  signal rd_burst : std_logic_vector(1 downto 0) := AXI_BURST_TYPE_INCR;

  -- Registered write handshake and completion response.
  signal awready_q : std_logic                    := '1';
  signal wready_q  : std_logic                    := '0';
  signal bid_q     : std_logic_vector(3 downto 0) := (others => '0');
  signal bresp_q   : std_logic_vector(1 downto 0) := AXI_RESPONSE_OKAY;
  signal bvalid_q  : std_logic                    := '0';

  -- Registered read handshake, response and last-beat indication.
  signal arready_q : std_logic                     := '1';
  signal rid_q     : std_logic_vector(3 downto 0)  := (others => '0');
  signal rdata_q   : std_logic_vector(31 downto 0) := (others => '0');
  signal rresp_q   : std_logic_vector(1 downto 0)  := AXI_RESPONSE_OKAY;
  signal rlast_q   : std_logic                     := '0';
  signal rvalid_q  : std_logic                     := '0';

begin

  awready <= awready_q;
  wready  <= wready_q;
  bid     <= bid_q;
  bresp   <= bresp_q;
  bvalid  <= bvalid_q;

  arready <= arready_q;
  rid     <= rid_q;
  rdata   <= rdata_q;
  rresp   <= rresp_q;
  rlast   <= rlast_q;
  rvalid  <= rvalid_q;

  -- Advance AXI read and write channels on rising edges with asynchronous active-low reset.
  p_axi_channels : process (aclk, aresetn)

    -- Decode the memory index and prepare the selected data lanes.
    variable idx     : integer range 0 to MEM_DEPTH - 1;
    variable word_v  : std_logic_vector(31 downto 0);
    variable next_a  : unsigned(31 downto 0);
    variable cur_err : std_logic;

  begin

    if aresetn = '0' then
      memory    <= (others => (others => '0'));
      wr_st     <= STATE_W_IDLE;
      wr_id     <= (others => '0');
      wr_addr   <= (others => '0');
      wr_rem    <= (others => '0');
      wr_burst  <= AXI_BURST_TYPE_INCR;
      wr_err    <= '0';
      awready_q <= '1';
      wready_q  <= '0';
      bid_q     <= (others => '0');
      bresp_q   <= AXI_RESPONSE_OKAY;
      bvalid_q  <= '0';

      rd_st     <= STATE_R_IDLE;
      rd_id     <= (others => '0');
      rd_addr   <= (others => '0');
      rd_rem    <= (others => '0');
      rd_burst  <= AXI_BURST_TYPE_INCR;
      arready_q <= '1';
      rid_q     <= (others => '0');
      rdata_q   <= (others => '0');
      rresp_q   <= AXI_RESPONSE_OKAY;
      rlast_q   <= '0';
      rvalid_q  <= '0';
    elsif rising_edge(aclk) then
      -- Write FSM
      case wr_st is

        when STATE_W_IDLE =>

          awready_q <= '1';
          wready_q  <= '0';
          bvalid_q  <= '0';
          if awvalid = '1' and awready_q = '1' then
            wr_id     <= awid;
            wr_addr   <= unsigned(awaddr);
            wr_rem    <= unsigned(awlen);
            wr_burst  <= awburst;
            wr_err    <= '0';
            awready_q <= '0';
            wready_q  <= '1';
            wr_st     <= STATE_W_DATA;
          end if;

        when STATE_W_DATA =>

          if wvalid = '1' and wready_q = '1' then
            cur_err := wr_err;
            if wr_addr(31 downto 8) /= x"000000" then
              cur_err := '1';
            else
              idx    := to_integer(wr_addr(7 downto 2));
              word_v := memory(idx);

              for b in 0 to 3 loop

                if wstrb(b) = '1' then
                  word_v(8 * b + 7 downto 8 * b) := wdata(8 * b + 7 downto 8 * b);
                end if;

              end loop;

              memory(idx) <= word_v;
            end if;
            wr_err <= cur_err;

            if wr_burst = AXI_BURST_TYPE_INCR then
              wr_addr <= wr_addr + 4;
            end if;

            if wlast = '1' or wr_rem = 0 then
              wready_q <= '0';
              bid_q    <= wr_id;
              if cur_err = '1' then
                bresp_q <= AXI_RESPONSE_SLAVE_ERROR;
              else
                bresp_q <= AXI_RESPONSE_OKAY;
              end if;
              bvalid_q <= '1';
              wr_st    <= STATE_W_RESP;
            else
              wr_rem <= wr_rem - 1;
            end if;
          end if;

        when STATE_W_RESP =>

          if bvalid_q = '1' and bready = '1' then
            bvalid_q  <= '0';
            awready_q <= '1';
            wr_st     <= STATE_W_IDLE;
          end if;

      end case;

      -- Read FSM
      case rd_st is

        when STATE_R_IDLE =>

          arready_q <= '1';
          rvalid_q  <= '0';
          rlast_q   <= '0';
          if arvalid = '1' and arready_q = '1' then
            rd_id     <= arid;
            rd_addr   <= unsigned(araddr);
            rd_rem    <= unsigned(arlen);
            rd_burst  <= arburst;
            arready_q <= '0';
            rid_q     <= arid;
            if unsigned(araddr(31 downto 8)) /= 0 then
              rdata_q <= (others => '0');
              rresp_q <= AXI_RESPONSE_SLAVE_ERROR;
            else
              idx     := to_integer(unsigned(araddr(7 downto 2)));
              rdata_q <= memory(idx);
              rresp_q <= AXI_RESPONSE_OKAY;
            end if;
            if unsigned(arlen) = 0 then
              rlast_q <= '1';
            else
              rlast_q <= '0';
            end if;
            rvalid_q <= '1';
            rd_st    <= STATE_R_DATA;
          end if;

        when STATE_R_DATA =>

          if rvalid_q = '1' and rready = '1' then
            if rd_rem = 0 then
              rvalid_q  <= '0';
              rlast_q   <= '0';
              arready_q <= '1';
              rd_st     <= STATE_R_IDLE;
            else
              if rd_burst = AXI_BURST_TYPE_INCR then
                next_a := rd_addr + 4;
              else
                next_a := rd_addr;
              end if;
              rd_addr <= next_a;
              rd_rem  <= rd_rem - 1;
              if next_a(31 downto 8) /= x"000000" then
                rdata_q <= (others => '0');
                rresp_q <= AXI_RESPONSE_SLAVE_ERROR;
              else
                idx     := to_integer(next_a(7 downto 2));
                rdata_q <= memory(idx);
                rresp_q <= AXI_RESPONSE_OKAY;
              end if;
              if rd_rem = 1 then
                rlast_q <= '1';
              else
                rlast_q <= '0';
              end if;
            end if;
          end if;

      end case;

    end if;

  end process p_axi_channels;

end architecture behavioral;
