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
--              AMBA4 AXI4 Bus Interface                                      --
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

-- Map the packaged bus pins to the native NoC peripheral interface.

entity peripheral_noc_axi4_vhdl is
  port (
    -- Clock and reset for this interface.
    s_axi_aclk    : in    std_logic;
    s_axi_aresetn : in    std_logic;

    -- Active-high level interrupt from any enabled receive mailbox
    irq : out   std_logic;

    -- AXI4 Write Address Channel (AW)
    s_axi_awid     : in    std_logic_vector(3 downto 0);
    s_axi_awaddr   : in    std_logic_vector(11 downto 0);
    s_axi_awlen    : in    std_logic_vector(7 downto 0);
    s_axi_awsize   : in    std_logic_vector(2 downto 0);
    s_axi_awburst  : in    std_logic_vector(1 downto 0);
    s_axi_awlock   : in    std_logic;
    s_axi_awcache  : in    std_logic_vector(3 downto 0);
    s_axi_awprot   : in    std_logic_vector(2 downto 0);
    s_axi_awqos    : in    std_logic_vector(3 downto 0);
    s_axi_awregion : in    std_logic_vector(3 downto 0);
    s_axi_awvalid  : in    std_logic;
    s_axi_awready  : out   std_logic;

    -- AXI4 Write Data Channel (W)
    s_axi_wdata  : in    std_logic_vector(31 downto 0);
    s_axi_wstrb  : in    std_logic_vector(3 downto 0);
    s_axi_wlast  : in    std_logic;
    s_axi_wvalid : in    std_logic;
    s_axi_wready : out   std_logic;

    -- AXI4 Write Response Channel (B)
    s_axi_bid    : out   std_logic_vector(3 downto 0);
    s_axi_bresp  : out   std_logic_vector(1 downto 0);
    s_axi_bvalid : out   std_logic;
    s_axi_bready : in    std_logic;

    -- AXI4 Read Address Channel (AR)
    s_axi_arid     : in    std_logic_vector(3 downto 0);
    s_axi_araddr   : in    std_logic_vector(11 downto 0);
    s_axi_arlen    : in    std_logic_vector(7 downto 0);
    s_axi_arsize   : in    std_logic_vector(2 downto 0);
    s_axi_arburst  : in    std_logic_vector(1 downto 0);
    s_axi_arlock   : in    std_logic;
    s_axi_arcache  : in    std_logic_vector(3 downto 0);
    s_axi_arprot   : in    std_logic_vector(2 downto 0);
    s_axi_arqos    : in    std_logic_vector(3 downto 0);
    s_axi_arregion : in    std_logic_vector(3 downto 0);
    s_axi_arvalid  : in    std_logic;
    s_axi_arready  : out   std_logic;

    -- AXI4 Read Data Channel (R)
    s_axi_rid    : out   std_logic_vector(3 downto 0);
    s_axi_rdata  : out   std_logic_vector(31 downto 0);
    s_axi_rresp  : out   std_logic_vector(1 downto 0);
    s_axi_rlast  : out   std_logic;
    s_axi_rvalid : out   std_logic;
    s_axi_rready : in    std_logic
  );
end entity peripheral_noc_axi4_vhdl;

-- Keep the IP bus naming separate from the core port names.

architecture rtl of peripheral_noc_axi4_vhdl is

begin

  -- The AXI interconnect selects a 4 KB page. The NoC decodes local byte offsets.
  u_peripheral : entity work.peripheral_noc_axi4
    port map (
      aclk     => s_axi_aclk,
      aresetn  => s_axi_aresetn,
      irq      => irq,
      awid     => s_axi_awid,
      awaddr   => x"00000" & s_axi_awaddr,
      awlen    => s_axi_awlen,
      awsize   => s_axi_awsize,
      awburst  => s_axi_awburst,
      awlock   => s_axi_awlock,
      awcache  => s_axi_awcache,
      awprot   => s_axi_awprot,
      awqos    => s_axi_awqos,
      awregion => s_axi_awregion,
      awvalid  => s_axi_awvalid,
      awready  => s_axi_awready,
      wdata    => s_axi_wdata,
      wstrb    => s_axi_wstrb,
      wlast    => s_axi_wlast,
      wvalid   => s_axi_wvalid,
      wready   => s_axi_wready,
      bid      => s_axi_bid,
      bresp    => s_axi_bresp,
      bvalid   => s_axi_bvalid,
      bready   => s_axi_bready,
      arid     => s_axi_arid,
      araddr   => x"00000" & s_axi_araddr,
      arlen    => s_axi_arlen,
      arsize   => s_axi_arsize,
      arburst  => s_axi_arburst,
      arlock   => s_axi_arlock,
      arcache  => s_axi_arcache,
      arprot   => s_axi_arprot,
      arqos    => s_axi_arqos,
      arregion => s_axi_arregion,
      arvalid  => s_axi_arvalid,
      arready  => s_axi_arready,
      rid      => s_axi_rid,
      rdata    => s_axi_rdata,
      rresp    => s_axi_rresp,
      rlast    => s_axi_rlast,
      rvalid   => s_axi_rvalid,
      rready   => s_axi_rready
    );

end architecture rtl;
