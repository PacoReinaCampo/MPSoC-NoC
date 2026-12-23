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
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;
  use work.peripheral_axi4_pkg.all;

-- Bridge the AXI4 register interface to the per-tile transmit and receive endpoints.

entity peripheral_noc_axi4 is
  generic (
    -- Choose the number of mesh axes and their extents.
    DIMENSIONS      : positive                      := 2;
    MESH_X          : positive                      := 2;
    MESH_Y          : positive                      := 2;
    MESH_Z          : positive                      := 1;
    MESH_T          : positive                      := 1;
    CHANNELS        : positive                      := 1;
    BUFFER_SIZE_IN  : positive                      := 4;
    BUFFER_SIZE_OUT : positive                      := 4;
    ID_WIDTH        : positive                      := 4;
    BASE_ADDR       : std_logic_vector(31 downto 0) := x"00000000"
  );
  port (
    -- Clock and reset for this interface.
    aclk    : in    std_logic;
    aresetn : in    std_logic;

    -- Active-high level interrupt from any enabled receive mailbox
    irq : out   std_logic;

    -- AXI4 Write Address Channel (AW)
    awid     : in    std_logic_vector(ID_WIDTH - 1 downto 0);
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

    -- AXI4 Write Data Channel (W)
    wdata  : in    std_logic_vector(31 downto 0);
    wstrb  : in    std_logic_vector(3 downto 0);
    wlast  : in    std_logic;
    wvalid : in    std_logic;
    wready : out   std_logic;

    -- AXI4 Write Response Channel (B)
    bid    : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    bresp  : out   std_logic_vector(1 downto 0);
    bvalid : out   std_logic;
    bready : in    std_logic;

    -- AXI4 Read Address Channel (AR)
    arid     : in    std_logic_vector(ID_WIDTH - 1 downto 0);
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

    -- AXI4 Read Data Channel (R)
    rid    : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    rdata  : out   std_logic_vector(31 downto 0);
    rresp  : out   std_logic_vector(1 downto 0);
    rlast  : out   std_logic;
    rvalid : out   std_logic;
    rready : in    std_logic
  );
end entity peripheral_noc_axi4;

-- Decode tile accesses and pass packet headers and payloads through the selected mesh.

architecture rtl of peripheral_noc_axi4 is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_noc_mesh2d
    generic (
      -- Configure the payload width in bits and the link geometry.
      FLIT_WIDTH       : integer := 32;
      CHANNELS         : integer := 1;
      ENABLE_VCHANNELS : integer := 1;
      X                : integer := 2;
      Y                : integer := 2;
      BUFFER_SIZE_IN   : integer := 4;
      BUFFER_SIZE_OUT  : integer := 4;
      NODES            : integer := 4
    );
    port (
      -- Clock and reset for this interface.
      clk       : in    std_logic;
      rst       : in    std_logic;
      in_flit   : in    std_logic_3array_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
      in_last   : in    std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      in_valid  : in    std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      in_ready  : out   std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      out_flit  : out   std_logic_3array_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
      out_last  : out   std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      out_valid : out   std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      out_ready : in    std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)
    );
  end component;

  component peripheral_noc_mesh3d
    generic (
      -- Configure the payload width in bits and the link geometry.
      FLIT_WIDTH       : integer := 32;
      CHANNELS         : integer := 1;
      ENABLE_VCHANNELS : integer := 1;
      X                : integer := 2;
      Y                : integer := 2;
      Z                : integer := 2;
      BUFFER_SIZE_IN   : integer := 4;
      BUFFER_SIZE_OUT  : integer := 4;
      NODES            : integer := 8
    );
    port (
      -- Clock and reset for this interface.
      clk       : in    std_logic;
      rst       : in    std_logic;
      in_flit   : in    std_logic_3array_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
      in_last   : in    std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      in_valid  : in    std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      in_ready  : out   std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      out_flit  : out   std_logic_3array_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
      out_last  : out   std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      out_valid : out   std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      out_ready : in    std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)
    );
  end component;

  component peripheral_noc_mesh4d
    generic (
      -- Configure the payload width in bits and the link geometry.
      FLIT_WIDTH       : integer := 32;
      CHANNELS         : integer := 1;
      ENABLE_VCHANNELS : integer := 1;
      T                : integer := 2;
      X                : integer := 2;
      Y                : integer := 2;
      Z                : integer := 2;
      BUFFER_SIZE_IN   : integer := 4;
      BUFFER_SIZE_OUT  : integer := 4;
      NODES            : integer := 16
    );
    port (
      -- Clock and reset for this interface.
      clk       : in    std_logic;
      rst       : in    std_logic;
      in_flit   : in    std_logic_3array_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
      in_last   : in    std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      in_valid  : in    std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      in_ready  : out   std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      out_flit  : out   std_logic_3array_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
      out_last  : out   std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      out_valid : out   std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
      out_ready : in    std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)
    );
  end component;

  ------------------------------------------------------------------------------
  -- Helper Functions
  ------------------------------------------------------------------------------

  -- Use a unit extent for dimensions absent from this topology.

  function eff_dim (
    -- Topology rank, selected axis and configured extent.
    dims : positive;
    min_dim : positive;
    val : positive
  ) return positive is
  begin

    if dims >= min_dim then
      return val;
    else
      return 1;
    end if;

  end function eff_dim;

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Flit width and derived mesh geometry for the register interface.
  constant FLIT_WIDTH  : integer  := 32;
  constant EFF_Z       : positive := eff_dim(DIMENSIONS, 3, MESH_Z);
  constant EFF_T       : positive := eff_dim(DIMENSIONS, 4, MESH_T);
  constant NODES       : positive := MESH_X * MESH_Y * EFF_Z * EFF_T;
  constant TILE_STRIDE : positive := 32;
  constant WINDOW_SIZE : positive := NODES * TILE_STRIDE;

  -- Per-tile 32-byte register map (word offsets 0..7)
  constant REG_TX_DATA    : std_logic_vector(2 downto 0) := "000";
  constant REG_TX_DEST    : std_logic_vector(2 downto 0) := "001";
  constant REG_COMMAND    : std_logic_vector(2 downto 0) := "010";
  constant REG_RX_DATA    : std_logic_vector(2 downto 0) := "011";
  constant REG_RX_SOURCE  : std_logic_vector(2 downto 0) := "100";
  constant REG_STATUS     : std_logic_vector(2 downto 0) := "101";
  constant REG_IRQ_ENABLE : std_logic_vector(2 downto 0) := "110";
  constant REG_NODE_INFO  : std_logic_vector(2 downto 0) := "111";

  -- Endpoint TX FSM states (2-flit wormhole packet: header + payload)
  constant STATE_TX_IDLE    : std_logic_vector(1 downto 0) := "00";
  constant STATE_TX_HEADER  : std_logic_vector(1 downto 0) := "01";
  constant STATE_TX_PAYLOAD : std_logic_vector(1 downto 0) := "10";

  -- Endpoint RX FSM states
  constant STATE_RX_WAIT_HDR  : std_logic := '0';
  constant STATE_RX_WAIT_DATA : std_logic := '1';

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  -- Reset distributed to the mesh and router logic.
  signal noc_rst : std_logic;

  -- Core NoC mesh local port interfaces
  signal mesh_in_flit  : std_logic_3array_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
  signal mesh_in_last  : std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
  signal mesh_in_valid : std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
  signal mesh_in_ready : std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);

  -- Return traffic from the mesh to the tile mailboxes.
  signal mesh_out_flit  : std_logic_3array_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0)(FLIT_WIDTH - 1 downto 0);
  signal mesh_out_last  : std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
  signal mesh_out_valid : std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);
  signal mesh_out_ready : std_logic_matrix_t(NODES - 1 downto 0)(CHANNELS - 1 downto 0);

  -- Per-tile endpoint registers
  signal tx_data_q     : std_logic_matrix_t(NODES - 1 downto 0)(31 downto 0);
  signal tx_dest_q     : std_logic_matrix_t(NODES - 1 downto 0)(7 downto 0);
  signal tx_pkt_data_q : std_logic_matrix_t(NODES - 1 downto 0)(31 downto 0);
  signal tx_pkt_dest_q : std_logic_matrix_t(NODES - 1 downto 0)(7 downto 0);
  signal tx_state_q    : std_logic_matrix_t(NODES - 1 downto 0)(1 downto 0);

  -- Track the expected flit and retain received source and data.
  signal rx_state_q   : std_logic_vector(NODES - 1 downto 0);
  signal rx_hdr_src_q : std_logic_matrix_t(NODES - 1 downto 0)(7 downto 0);
  signal rx_valid_q   : std_logic_vector(NODES - 1 downto 0);
  signal rx_source_q  : std_logic_matrix_t(NODES - 1 downto 0)(7 downto 0);
  signal rx_data_q    : std_logic_matrix_t(NODES - 1 downto 0)(31 downto 0);

  -- Per-tile interrupt masks and pending indications.
  signal irq_enable_q : std_logic_vector(NODES - 1 downto 0);
  signal tile_irq     : std_logic_vector(NODES - 1 downto 0);

  -- AXI4 Write Address burst tracker
  signal aw_active_q : std_logic;
  signal aw_addr_q   : std_logic_vector(31 downto 0);
  signal aw_count_q  : unsigned(8 downto 0);
  signal aw_left_q   : unsigned(8 downto 0);
  signal aw_size_q   : std_logic_vector(2 downto 0);
  signal aw_burst_q  : std_logic_vector(1 downto 0);
  signal aw_id_q     : std_logic_vector(ID_WIDTH - 1 downto 0);
  signal aw_resp_q   : std_logic_vector(1 downto 0);
  signal aw_bad_q    : std_logic;

  -- AXI4 Write Data single-beat buffer
  signal w_valid_q : std_logic;
  signal w_data_q  : std_logic_vector(31 downto 0);
  signal w_strb_q  : std_logic_vector(3 downto 0);
  signal w_last_q  : std_logic;

  -- AXI4 Write Response buffer
  signal b_valid_q : std_logic;
  signal b_id_q    : std_logic_vector(ID_WIDTH - 1 downto 0);
  signal b_resp_q  : std_logic_vector(1 downto 0);

  -- AXI4 Read Address burst tracker
  signal ar_active_q : std_logic;
  signal ar_addr_q   : std_logic_vector(31 downto 0);
  signal ar_count_q  : unsigned(8 downto 0);
  signal ar_left_q   : unsigned(8 downto 0);
  signal ar_size_q   : std_logic_vector(2 downto 0);
  signal ar_burst_q  : std_logic_vector(1 downto 0);
  signal ar_id_q     : std_logic_vector(ID_WIDTH - 1 downto 0);
  signal ar_bad_q    : std_logic;

  -- AXI4 Read Data response buffer
  signal r_valid_q : std_logic;
  signal r_id_q    : std_logic_vector(ID_WIDTH - 1 downto 0);
  signal r_data_q  : std_logic_vector(31 downto 0);
  signal r_resp_q  : std_logic_vector(1 downto 0);
  signal r_last_q  : std_logic;

  -- Internal handshake outputs
  signal awready_int : std_logic;
  signal wready_int  : std_logic;
  signal arready_int : std_logic;

  -- Combinational write-beat & read-beat decode
  signal wr_fire       : std_logic;
  signal wr_exp_last   : std_logic;
  signal wr_tile       : natural range 0 to NODES - 1;
  signal wr_reg        : std_logic_vector(2 downto 0);
  signal wr_new_val    : std_logic_vector(31 downto 0);
  signal wr_accum_resp : std_logic_vector(1 downto 0);
  signal wr_commit     : std_logic;

  -- Read transfer and receive mailbox consumption controls.
  signal rd_fire       : std_logic;
  signal rd_tile       : natural range 0 to NODES - 1;
  signal rd_beat_data  : std_logic_vector(31 downto 0);
  signal rd_beat_resp  : std_logic_vector(1 downto 0);
  signal rd_consume_rx : std_logic;

  -- Decode the byte lanes selected by transfer size and address.

  function axi_lanes (
    -- Low address bits and transfer size.
    addr_lo : std_logic_vector(1 downto 0);
    sz      : std_logic_vector(2 downto 0)
  ) return std_logic_vector is
  begin

    case sz is

      when AXI_BURST_SIZE_BYTE =>

        case addr_lo is

          when "00" => return "0001";

          when "01" => return "0010";

          when "10" => return "0100";

          when others => return "1000";

        end case;

      when AXI_BURST_SIZE_HALF =>

        if addr_lo(0) = '1' then
          return "0000";
        elsif addr_lo(1) = '1' then
          return "1100";
        else
          return "0011";
        end if;

      when AXI_BURST_SIZE_WORD =>

        if addr_lo = "00" then
          return "1111";
        else
          return "0000";
        end if;

      when others =>

        return "0000";

    end case;

  end function axi_lanes;

  -- Replicate each byte strobe across its eight data bits.

  function expand_mask (
    -- Mask with one bit per byte lane.
    m : std_logic_vector(3 downto 0)
  ) return std_logic_vector is

    -- Data and status returned by the register access.
    variable res : std_logic_vector(31 downto 0);

  begin

    for b in 0 to 3 loop

      if m(b) = '1' then
        res(8 * b + 7 downto 8 * b) := x"FF";
      else
        res(8 * b + 7 downto 8 * b) := x"00";
      end if;

    end loop;

    return res;

  end function expand_mask;

  -- Check whether the requested burst satisfies the target restrictions.

  function axi_burst_ok (
    -- Transfer address and access attributes.
    addr     : std_logic_vector(31 downto 0);
    count    : unsigned(8 downto 0);
    sz       : std_logic_vector(2 downto 0);
    burst    : std_logic_vector(1 downto 0);
    lock_bit : std_logic
  ) return boolean is

    -- Address increment in bytes for this burst.
    variable step_v  : natural;
    variable low_off : natural;
    variable cnt_n   : natural;

  begin

    if axi_lanes(addr(1 downto 0), sz) = "0000" or lock_bit = '1' or burst = AXI_BURST_TYPE_RSRV then
      return false;
    end if;

    step_v  := to_integer(shift_left(to_unsigned(1, 8), to_integer(unsigned(sz))));
    low_off := to_integer(unsigned(addr(11 downto 0)));
    cnt_n   := to_integer(count);

    if burst = AXI_BURST_TYPE_FIXED then
      return (cnt_n <= 16) and ((low_off + step_v) <= 4096);
    elsif burst = AXI_BURST_TYPE_INCR then
      return ((low_off + cnt_n * step_v) <= 4096);
    else
      return (cnt_n = 2) or (cnt_n = 4) or (cnt_n = 8) or (cnt_n = 16);
    end if;

  end function axi_burst_ok;

  -- Compute the next beat address for the requested burst type.

  function axi_burst_next (
    -- Transfer address and access attributes.
    addr  : std_logic_vector(31 downto 0);
    count : unsigned(8 downto 0);
    sz    : std_logic_vector(2 downto 0);
    burst : std_logic_vector(1 downto 0)
  ) return std_logic_vector is

    -- Intermediate values for decoding an accepted register access.
    variable addr_u    : unsigned(31 downto 0);
    variable step_u    : unsigned(31 downto 0);
    variable span_u    : unsigned(31 downto 0);
    variable wrap_mask : unsigned(31 downto 0);
    variable sh_n      : natural;

  begin

    if burst = AXI_BURST_TYPE_FIXED or unsigned(sz) > 2 then
      return addr;
    end if;

    sh_n   := to_integer(unsigned(sz));
    addr_u := unsigned(addr);
    step_u := shift_left(to_unsigned(1, 32), sh_n);
    span_u := shift_left(resize(count, 32), sh_n);

    if burst = AXI_BURST_TYPE_WRAP and span_u > 0 then
      wrap_mask := span_u - 1;
      if (addr_u and wrap_mask) = (span_u - step_u) then
        return std_logic_vector(addr_u - (span_u - step_u));
      end if;
    end if;

    return std_logic_vector(addr_u + step_u);

  end function axi_burst_next;

begin

  -- Parameter sanity checks
  a_dimensions : assert (DIMENSIONS >= 2 and DIMENSIONS <= 4)
    report "peripheral_noc_axi4: DIMENSIONS must be 2, 3, or 4"
    severity failure;
  -- Reject an unsupported tile count configuration.
  a_tile_count : assert (NODES <= 32)
    report "peripheral_noc_axi4: total NODES must be between 1 and 32"
    severity failure;
  -- Reject an unsupported id width configuration.
  a_id_width : assert (ID_WIDTH >= 1 and ID_WIDTH <= 16)
    report "peripheral_noc_axi4: ID_WIDTH must be between 1 and 16"
    severity failure;
  -- Reject an unsupported base alignment configuration.
  a_base_alignment : assert (BASE_ADDR(1 downto 0) = "00")
    report "peripheral_noc_axi4: BASE_ADDR must be word aligned"
    severity failure;

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Core NoC uses active-high synchronous reset
  noc_rst <= not aresetn;

  -- Generalized 2D / 3D / 4D NoC topology instantiation

  gen_mesh2d : if gen_mesh2d_enabled : DIMENSIONS = 2 generate
    -- Route local tile traffic through the selected mesh geometry.
    u_noc_mesh2d : peripheral_noc_mesh2d
      generic map (
        FLIT_WIDTH       => FLIT_WIDTH,
        CHANNELS         => CHANNELS,
        ENABLE_VCHANNELS => 1,
        X                => MESH_X,
        Y                => MESH_Y,
        BUFFER_SIZE_IN   => BUFFER_SIZE_IN,
        BUFFER_SIZE_OUT  => BUFFER_SIZE_OUT,
        NODES            => NODES
      )
      port map (
        clk       => aclk,
        rst       => noc_rst,
        in_flit   => mesh_in_flit,
        in_last   => mesh_in_last,
        in_valid  => mesh_in_valid,
        in_ready  => mesh_in_ready,
        out_flit  => mesh_out_flit,
        out_last  => mesh_out_last,
        out_valid => mesh_out_valid,
        out_ready => mesh_out_ready
      );

  end generate gen_mesh2d;

  -- Instantiate the 3D topology when selected by the dimension count.

  gen_mesh3d : if gen_mesh3d_enabled : DIMENSIONS = 3 generate
    -- Route local tile traffic through the selected mesh geometry.
    u_noc_mesh3d : peripheral_noc_mesh3d
      generic map (
        FLIT_WIDTH       => FLIT_WIDTH,
        CHANNELS         => CHANNELS,
        ENABLE_VCHANNELS => 1,
        X                => MESH_X,
        Y                => MESH_Y,
        Z                => EFF_Z,
        BUFFER_SIZE_IN   => BUFFER_SIZE_IN,
        BUFFER_SIZE_OUT  => BUFFER_SIZE_OUT,
        NODES            => NODES
      )
      port map (
        clk       => aclk,
        rst       => noc_rst,
        in_flit   => mesh_in_flit,
        in_last   => mesh_in_last,
        in_valid  => mesh_in_valid,
        in_ready  => mesh_in_ready,
        out_flit  => mesh_out_flit,
        out_last  => mesh_out_last,
        out_valid => mesh_out_valid,
        out_ready => mesh_out_ready
      );

  end generate gen_mesh3d;

  -- Instantiate the 4D topology when selected by the dimension count.

  gen_mesh4d : if gen_mesh4d_enabled : DIMENSIONS = 4 generate
    -- Route local tile traffic through the selected mesh geometry.
    u_noc_mesh4d : peripheral_noc_mesh4d
      generic map (
        FLIT_WIDTH       => FLIT_WIDTH,
        CHANNELS         => CHANNELS,
        ENABLE_VCHANNELS => 1,
        T                => EFF_T,
        X                => MESH_X,
        Y                => MESH_Y,
        Z                => EFF_Z,
        BUFFER_SIZE_IN   => BUFFER_SIZE_IN,
        BUFFER_SIZE_OUT  => BUFFER_SIZE_OUT,
        NODES            => NODES
      )
      port map (
        clk       => aclk,
        rst       => noc_rst,
        in_flit   => mesh_in_flit,
        in_last   => mesh_in_last,
        in_valid  => mesh_in_valid,
        in_ready  => mesh_in_ready,
        out_flit  => mesh_out_flit,
        out_last  => mesh_out_last,
        out_valid => mesh_out_valid,
        out_ready => mesh_out_ready
      );

  end generate gen_mesh4d;

  -- Per-tile NoC local port wiring and interrupt aggregation

  gen_tile_io : for g in 0 to NODES - 1 generate
    -- Encode the source tile in the packet header.
    constant TILE_ID_U8 : std_logic_vector(7 downto 0) := std_logic_vector(to_unsigned(g, 8));

  begin
    mesh_in_valid(g)(0)  <= '1' when (tx_state_q(g) = STATE_TX_HEADER or tx_state_q(g) = STATE_TX_PAYLOAD) else '0';
    mesh_in_last(g)(0)   <= '1' when (tx_state_q(g) = STATE_TX_PAYLOAD) else '0';
    mesh_in_flit(g)(0)   <= (tx_pkt_dest_q(g)(4 downto 0) & "00000000000" & tx_pkt_dest_q(g) & TILE_ID_U8)
                            when (tx_state_q(g) = STATE_TX_HEADER) else tx_pkt_data_q(g);
    mesh_out_ready(g)(0) <= not rx_valid_q(g);

    -- Tie off channels that carry no tile traffic.

    gen_unused_vc : for c in 1 to CHANNELS - 1 generate
      mesh_in_valid(g)(c)  <= '0';
      mesh_in_last(g)(c)   <= '0';
      mesh_in_flit(g)(c)   <= (others => '0');
      mesh_out_ready(g)(c) <= '0';
    end generate gen_unused_vc;

    tile_irq(g) <= irq_enable_q(g) and rx_valid_q(g);
  end generate gen_tile_io;

  irq <= reduce_or(tile_irq);

  -- Strictly registered AXI4 handshake outputs
  awready_int <= aresetn and (not aw_active_q) and (not b_valid_q);
  wready_int  <= aresetn and (not w_valid_q) and (not b_valid_q);
  arready_int <= aresetn and (not ar_active_q) and (not r_valid_q);

  awready <= awready_int;
  wready  <= wready_int;
  arready <= arready_int;

  bvalid <= b_valid_q;
  bid    <= b_id_q;
  bresp  <= b_resp_q;

  rvalid <= r_valid_q;
  rid    <= r_id_q;
  rdata  <= r_data_q;
  rresp  <= r_resp_q;
  rlast  <= r_last_q;

  -- Combinational write-beat & read-beat evaluation
  p_decode_access : process (all)

    -- Geometry fields packed into the node information register.
    variable z_info        : std_logic_vector(3 downto 0);
    variable t_info        : std_logic_vector(3 downto 0);
    variable wr_fire_v     : std_logic;
    variable wr_exp_last_v : std_logic;
    variable wr_delta_u    : unsigned(31 downto 0);
    variable wr_in_win     : boolean;
    variable wr_tile_v     : natural range 0 to NODES - 1;
    variable wr_reg_v      : std_logic_vector(2 downto 0);
    variable wr_lanes_v    : std_logic_vector(3 downto 0);
    variable wr_bmask_v    : std_logic_vector(31 downto 0);
    variable wr_cur_v      : std_logic_vector(31 downto 0);
    variable wr_new_v      : std_logic_vector(31 downto 0);
    variable wr_resp_v     : std_logic_vector(1 downto 0);
    variable wr_commit_v   : std_logic;
    variable wr_idle_b     : std_logic;

    -- Intermediate values for decoding an accepted register access.
    variable rd_delta_u   : unsigned(31 downto 0);
    variable rd_in_win    : boolean;
    variable rd_tile_v    : natural range 0 to NODES - 1;
    variable rd_reg_v     : std_logic_vector(2 downto 0);
    variable rd_lanes_v   : std_logic_vector(3 downto 0);
    variable rd_bmask_v   : std_logic_vector(31 downto 0);
    variable rd_cur_v     : std_logic_vector(31 downto 0);
    variable rd_data_v    : std_logic_vector(31 downto 0);
    variable rd_resp_v    : std_logic_vector(1 downto 0);
    variable rd_consume_v : std_logic;
    variable rd_idle_b    : std_logic;

  begin

    if DIMENSIONS >= 3 then
      z_info := std_logic_vector(to_unsigned(EFF_Z, 4));
    else
      z_info := (others => '0');
    end if;

    if DIMENSIONS = 4 then
      t_info := std_logic_vector(to_unsigned(EFF_T, 4));
    else
      t_info := (others => '0');
    end if;

    -- Write beat evaluation
    wr_fire_v := aw_active_q and w_valid_q;

    if aw_left_q = to_unsigned(1, 9) then
      wr_exp_last_v := '1';
    else
      wr_exp_last_v := '0';
    end if;

    wr_delta_u := unsigned(aw_addr_q) - unsigned(BASE_ADDR);
    wr_in_win  := (wr_delta_u < to_unsigned(WINDOW_SIZE, 32));
    wr_tile_v  := 0;

    if wr_in_win then
      wr_tile_v := to_integer(wr_delta_u(9 downto 5));
    end if;

    wr_reg_v   := std_logic_vector(wr_delta_u(4 downto 2));
    wr_lanes_v := axi_lanes(aw_addr_q(1 downto 0), aw_size_q);
    wr_bmask_v := expand_mask(w_strb_q);

    wr_cur_v := (others => '0');

    if wr_in_win then
      if tx_state_q(wr_tile_v) = STATE_TX_IDLE then
        wr_idle_b := '1';
      else
        wr_idle_b := '0';
      end if;

      case wr_reg_v is

        when REG_TX_DATA =>

          wr_cur_v := tx_data_q(wr_tile_v);

        when REG_TX_DEST =>

          wr_cur_v := x"000000" & tx_dest_q(wr_tile_v);

        when REG_RX_DATA =>

          if rx_valid_q(wr_tile_v) = '1' then
            wr_cur_v := rx_data_q(wr_tile_v);
          else
            wr_cur_v := (others => '0');
          end if;

        when REG_RX_SOURCE =>

          wr_cur_v := x"000000" & rx_source_q(wr_tile_v);

        when REG_STATUS =>

          wr_cur_v := (31 downto 2 => '0') & rx_valid_q(wr_tile_v) & wr_idle_b;

        when REG_IRQ_ENABLE =>

          wr_cur_v := (31 downto 1 => '0') & irq_enable_q(wr_tile_v);

        when REG_NODE_INFO =>

          wr_cur_v := t_info & z_info &
                      std_logic_vector(to_unsigned(MESH_Y, 8)) &
                      std_logic_vector(to_unsigned(MESH_X, 8)) &
                      std_logic_vector(to_unsigned(wr_tile_v, 8));

        when others =>

          wr_cur_v := (others => '0');

      end case;

    end if;

    wr_new_v    := (wr_cur_v and not wr_bmask_v) or (w_data_q and wr_bmask_v);
    wr_resp_v   := AXI_RESPONSE_OKAY;
    wr_commit_v := '0';

    if w_last_q /= wr_exp_last_v or ((w_strb_q and not wr_lanes_v) /= "0000") or aw_bad_q = '1' then
      wr_resp_v := AXI_RESPONSE_SLAVE_ERROR;
    elsif not wr_in_win then
      wr_resp_v := AXI_RESPONSE_DECODE_ERROR;
    elsif w_strb_q /= "0000" then

      case wr_reg_v is

        when REG_TX_DATA =>

          wr_commit_v := '1';

        when REG_TX_DEST =>

          if unsigned(wr_new_v) >= to_unsigned(NODES, 32) then
            wr_resp_v := AXI_RESPONSE_SLAVE_ERROR;
          else
            wr_commit_v := '1';
          end if;

        when REG_COMMAND =>

          if wr_new_v(0) = '1' and tx_state_q(wr_tile_v) /= STATE_TX_IDLE then
            wr_resp_v := AXI_RESPONSE_SLAVE_ERROR;
          else
            wr_commit_v := '1';
          end if;

        when REG_IRQ_ENABLE =>

          wr_commit_v := '1';

        when others =>

          wr_resp_v := AXI_RESPONSE_SLAVE_ERROR;

      end case;

    end if;

    wr_fire     <= wr_fire_v;
    wr_exp_last <= wr_exp_last_v;
    wr_tile     <= wr_tile_v;
    wr_reg      <= wr_reg_v;
    wr_new_val  <= wr_new_v;
    wr_commit   <= wr_commit_v;

    if unsigned(wr_resp_v) > unsigned(aw_resp_q) then
      wr_accum_resp <= wr_resp_v;
    else
      wr_accum_resp <= aw_resp_q;
    end if;

    -- Read beat evaluation (writes have priority over reads)
    rd_fire    <= (not wr_fire_v) and ar_active_q and (not r_valid_q);
    rd_delta_u := unsigned(ar_addr_q) - unsigned(BASE_ADDR);
    rd_in_win  := (rd_delta_u < to_unsigned(WINDOW_SIZE, 32));
    rd_tile_v  := 0;

    if rd_in_win then
      rd_tile_v := to_integer(rd_delta_u(9 downto 5));
    end if;

    rd_reg_v   := std_logic_vector(rd_delta_u(4 downto 2));
    rd_lanes_v := axi_lanes(ar_addr_q(1 downto 0), ar_size_q);
    rd_bmask_v := expand_mask(rd_lanes_v);

    rd_cur_v := (others => '0');

    if rd_in_win then
      if tx_state_q(rd_tile_v) = STATE_TX_IDLE then
        rd_idle_b := '1';
      else
        rd_idle_b := '0';
      end if;

      case rd_reg_v is

        when REG_TX_DATA =>

          rd_cur_v := tx_data_q(rd_tile_v);

        when REG_TX_DEST =>

          rd_cur_v := x"000000" & tx_dest_q(rd_tile_v);

        when REG_RX_DATA =>

          if rx_valid_q(rd_tile_v) = '1' then
            rd_cur_v := rx_data_q(rd_tile_v);
          else
            rd_cur_v := (others => '0');
          end if;

        when REG_RX_SOURCE =>

          rd_cur_v := x"000000" & rx_source_q(rd_tile_v);

        when REG_STATUS =>

          rd_cur_v := (31 downto 2 => '0') & rx_valid_q(rd_tile_v) & rd_idle_b;

        when REG_IRQ_ENABLE =>

          rd_cur_v := (31 downto 1 => '0') & irq_enable_q(rd_tile_v);

        when REG_NODE_INFO =>

          rd_cur_v := t_info & z_info &
                      std_logic_vector(to_unsigned(MESH_Y, 8)) &
                      std_logic_vector(to_unsigned(MESH_X, 8)) &
                      std_logic_vector(to_unsigned(rd_tile_v, 8));

        when others =>

          rd_cur_v := (others => '0');

      end case;

    end if;

    rd_data_v    := (others => '0');
    rd_resp_v    := AXI_RESPONSE_OKAY;
    rd_consume_v := '0';

    if ar_bad_q = '1' or rd_lanes_v = "0000" then
      rd_resp_v := AXI_RESPONSE_SLAVE_ERROR;
    elsif not rd_in_win then
      rd_resp_v := AXI_RESPONSE_DECODE_ERROR;
    else
      rd_data_v := rd_cur_v and rd_bmask_v;
      if rd_reg_v = REG_RX_DATA then
        rd_consume_v := '1';
      end if;
    end if;

    rd_tile       <= rd_tile_v;
    rd_beat_data  <= rd_data_v;
    rd_beat_resp  <= rd_resp_v;
    rd_consume_rx <= rd_consume_v;

  end process p_decode_access;

  -- Sequential state update (AXI4 5-channel state + per-tile TX/RX endpoints)
  p_bus_and_tile_registers : process (aclk, aresetn)

    -- Include the extra bit needed for 256 beats.
    variable aw_cnt_v : unsigned(8 downto 0);
    -- Include the extra bit needed for 256 beats.
    variable ar_cnt_v : unsigned(8 downto 0);

  begin

    if aresetn = '0' then
      aw_active_q <= '0';
      aw_addr_q   <= (others => '0');
      aw_count_q  <= (others => '0');
      aw_left_q   <= (others => '0');
      aw_size_q   <= AXI_BURST_SIZE_WORD;
      aw_burst_q  <= AXI_BURST_TYPE_INCR;
      aw_id_q     <= (others => '0');
      aw_resp_q   <= AXI_RESPONSE_OKAY;
      aw_bad_q    <= '0';

      w_valid_q <= '0';
      w_data_q  <= (others => '0');
      w_strb_q  <= (others => '0');
      w_last_q  <= '0';

      b_valid_q <= '0';
      b_id_q    <= (others => '0');
      b_resp_q  <= AXI_RESPONSE_OKAY;

      ar_active_q <= '0';
      ar_addr_q   <= (others => '0');
      ar_count_q  <= (others => '0');
      ar_left_q   <= (others => '0');
      ar_size_q   <= AXI_BURST_SIZE_WORD;
      ar_burst_q  <= AXI_BURST_TYPE_INCR;
      ar_id_q     <= (others => '0');
      ar_bad_q    <= '0';

      r_valid_q <= '0';
      r_id_q    <= (others => '0');
      r_data_q  <= (others => '0');
      r_resp_q  <= AXI_RESPONSE_OKAY;
      r_last_q  <= '0';

      for i in 0 to NODES - 1 loop

        tx_data_q(i)     <= (others => '0');
        tx_dest_q(i)     <= (others => '0');
        tx_pkt_data_q(i) <= (others => '0');
        tx_pkt_dest_q(i) <= (others => '0');
        tx_state_q(i)    <= STATE_TX_IDLE;

        rx_state_q(i)   <= STATE_RX_WAIT_HDR;
        rx_hdr_src_q(i) <= (others => '0');
        rx_valid_q(i)   <= '0';
        rx_source_q(i)  <= (others => '0');
        rx_data_q(i)    <= (others => '0');

        irq_enable_q(i) <= '0';

      end loop;

    elsif rising_edge(aclk) then
      -- 1. Advance per-tile TX and RX endpoint FSMs on NoC handshakes
      for i in 0 to NODES - 1 loop

        if mesh_in_valid(i)(0) = '1' and mesh_in_ready(i)(0) = '1' then
          if tx_state_q(i) = STATE_TX_HEADER then
            tx_state_q(i) <= STATE_TX_PAYLOAD;
          elsif tx_state_q(i) = STATE_TX_PAYLOAD then
            tx_state_q(i) <= STATE_TX_IDLE;
          end if;
        end if;

        if mesh_out_valid(i)(0) = '1' and mesh_out_ready(i)(0) = '1' then
          if rx_state_q(i) = STATE_RX_WAIT_HDR then
            rx_hdr_src_q(i) <= mesh_out_flit(i)(0)(7 downto 0);
            if mesh_out_last(i)(0) = '1' then
              rx_source_q(i) <= mesh_out_flit(i)(0)(7 downto 0);
              rx_data_q(i)   <= mesh_out_flit(i)(0);
              rx_valid_q(i)  <= '1';
            else
              rx_state_q(i) <= STATE_RX_WAIT_DATA;
            end if;
          else
            rx_source_q(i) <= rx_hdr_src_q(i);
            rx_data_q(i)   <= mesh_out_flit(i)(0);
            rx_valid_q(i)  <= '1';
            rx_state_q(i)  <= STATE_RX_WAIT_HDR;
          end if;
        end if;

      end loop;

      -- 2. Complete B and R channel handshakes
      if b_valid_q = '1' and bready = '1' then
        b_valid_q <= '0';
      end if;
      if r_valid_q = '1' and rready = '1' then
        r_valid_q <= '0';
      end if;

      -- 3. Service active write beat or read beat
      if wr_fire = '1' then
        if wr_commit = '1' then

          case wr_reg is

            when REG_TX_DATA =>

              tx_data_q(wr_tile) <= wr_new_val;

            when REG_TX_DEST =>

              tx_dest_q(wr_tile) <= wr_new_val(7 downto 0);

            when REG_COMMAND =>

              if wr_new_val(0) = '1' then
                tx_pkt_dest_q(wr_tile) <= tx_dest_q(wr_tile);
                tx_pkt_data_q(wr_tile) <= tx_data_q(wr_tile);
                tx_state_q(wr_tile)    <= STATE_TX_HEADER;
              end if;

            when REG_IRQ_ENABLE =>

              irq_enable_q(wr_tile) <= wr_new_val(0);

            when others =>

              null;

          end case;

        end if;

        w_valid_q <= '0';
        aw_resp_q <= wr_accum_resp;
        aw_left_q <= aw_left_q - 1;

        if wr_exp_last = '1' or w_last_q = '1' then
          aw_active_q <= '0';
          b_valid_q   <= '1';
          b_id_q      <= aw_id_q;
          b_resp_q    <= wr_accum_resp;
        else
          aw_addr_q <= axi_burst_next(aw_addr_q, aw_count_q, aw_size_q, aw_burst_q);
        end if;
      elsif rd_fire = '1' then
        if rd_consume_rx = '1' then
          rx_valid_q(rd_tile) <= '0';
        end if;

        r_valid_q <= '1';
        r_id_q    <= ar_id_q;
        r_data_q  <= rd_beat_data;
        r_resp_q  <= rd_beat_resp;
        ar_left_q <= ar_left_q - 1;

        if ar_left_q = to_unsigned(1, 9) then
          r_last_q    <= '1';
          ar_active_q <= '0';
        else
          r_last_q  <= '0';
          ar_addr_q <= axi_burst_next(ar_addr_q, ar_count_q, ar_size_q, ar_burst_q);
        end if;
      end if;

      -- 4. Accept independent AW, W, and AR channel handshakes
      if awvalid = '1' and awready_int = '1' then
        aw_cnt_v    := resize(unsigned(awlen), 9) + 1;
        aw_active_q <= '1';
        aw_addr_q   <= awaddr;
        aw_count_q  <= aw_cnt_v;
        aw_left_q   <= aw_cnt_v;
        aw_size_q   <= awsize;
        aw_burst_q  <= awburst;
        aw_id_q     <= awid;
        if axi_burst_ok(awaddr, aw_cnt_v, awsize, awburst, awlock) then
          aw_bad_q  <= '0';
          aw_resp_q <= AXI_RESPONSE_OKAY;
        else
          aw_bad_q  <= '1';
          aw_resp_q <= AXI_RESPONSE_SLAVE_ERROR;
        end if;
      end if;

      if wvalid = '1' and wready_int = '1' then
        w_valid_q <= '1';
        w_data_q  <= wdata;
        w_strb_q  <= wstrb;
        w_last_q  <= wlast;
      end if;

      if arvalid = '1' and arready_int = '1' then
        ar_cnt_v    := resize(unsigned(arlen), 9) + 1;
        ar_active_q <= '1';
        ar_addr_q   <= araddr;
        ar_count_q  <= ar_cnt_v;
        ar_left_q   <= ar_cnt_v;
        ar_size_q   <= arsize;
        ar_burst_q  <= arburst;
        ar_id_q     <= arid;
        if axi_burst_ok(araddr, ar_cnt_v, arsize, arburst, arlock) then
          ar_bad_q <= '0';
        else
          ar_bad_q <= '1';
        end if;
      end if;
    end if;

  end process p_bus_and_tile_registers;

end architecture rtl;
