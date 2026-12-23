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
--              openMSP430 BackBone Bus Interface                             --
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
  use work.peripheral_bb_pkg.all;

-- Bridge the BB register interface to the per-tile transmit and receive endpoints.

entity peripheral_noc_bb is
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
    BASE_ADDR       : std_logic_vector(31 downto 0) := x"00000180"
  );
  port (
    -- Clock and reset for this interface.
    mclk    : in    std_logic;
    puc_rst : in    std_logic;

    -- Active-high level interrupt from any enabled receive mailbox
    irq : out   std_logic;

    -- openMSP430 16-bit BackBone bus interface (template_periph_16b)
    per_addr : in    std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
    per_en   : in    std_logic;
    per_we   : in    std_logic_vector(BB_WE_WIDTH - 1 downto 0);
    per_din  : in    std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    per_dout : out   std_logic_vector(BB_DATA_WIDTH - 1 downto 0)
  );
end entity peripheral_noc_bb;

-- Decode tile accesses and pass packet headers and payloads through the selected mesh.

architecture rtl of peripheral_noc_bb is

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
  signal rx_high_q    : std_logic_matrix_t(NODES - 1 downto 0)(15 downto 0);

  -- Per-tile interrupt masks and pending indications.
  signal irq_enable_q : std_logic_vector(NODES - 1 downto 0);
  signal tile_irq     : std_logic_vector(NODES - 1 downto 0);

  -- Combinational BackBone decode
  signal acc_sel     : std_logic;
  signal acc_tile    : natural range 0 to NODES - 1;
  signal acc_reg     : std_logic_vector(2 downto 0);
  signal acc_high    : std_logic;
  signal acc_is_read : std_logic;
  signal acc_cur_val : std_logic_vector(31 downto 0);
  signal acc_new_val : std_logic_vector(31 downto 0);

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

begin

  -- Parameter sanity checks
  a_dimensions : assert (DIMENSIONS >= 2 and DIMENSIONS <= 4)
    report "peripheral_noc_bb: DIMENSIONS must be 2, 3, or 4"
    severity failure;
  -- Reject an unsupported tile count configuration.
  a_tile_count : assert (NODES <= 32)
    report "peripheral_noc_bb: total NODES must be between 1 and 32"
    severity failure;
  -- Reject an unsupported base alignment configuration.
  a_base_alignment : assert (BASE_ADDR(1 downto 0) = "00")
    report "peripheral_noc_bb: BASE_ADDR must be word aligned"
    severity failure;
  -- Reject an unsupported peripheral range configuration.
  a_peripheral_range : assert (unsigned(BASE_ADDR) + to_unsigned(WINDOW_SIZE, 32) <= to_unsigned(32768, 32))
    report "peripheral_noc_bb: register window exceeds 32KB BackBone address space"
    severity failure;

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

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
        clk       => mclk,
        rst       => puc_rst,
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
        clk       => mclk,
        rst       => puc_rst,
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
        clk       => mclk,
        rst       => puc_rst,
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

  -- Combinational BackBone register decode & OR-bus read mux
  p_decode_access : process (all)

    -- Intermediate values for decoding an accepted register access.
    variable byte_addr : unsigned(31 downto 0);
    variable delta_u   : unsigned(31 downto 0);
    variable sel_v     : boolean;
    variable tile_idx  : natural range 0 to NODES - 1;
    variable reg_id    : std_logic_vector(2 downto 0);
    variable high_v    : std_logic;
    variable is_rd_v   : std_logic;
    variable mask_v    : std_logic_vector(3 downto 0);
    variable bmask_v   : std_logic_vector(31 downto 0);
    variable wdata32_v : std_logic_vector(31 downto 0);
    variable cur_val   : std_logic_vector(31 downto 0);
    variable new_val   : std_logic_vector(31 downto 0);
    variable z_info    : std_logic_vector(3 downto 0);
    variable t_info    : std_logic_vector(3 downto 0);
    variable tx_idle_b : std_logic;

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

    byte_addr := (31 downto 15 => '0') & unsigned(per_addr) & '0';
    delta_u   := byte_addr - unsigned(BASE_ADDR);
    sel_v     := (per_en = '1') and (delta_u < to_unsigned(WINDOW_SIZE, 32));
    tile_idx  := 0;

    if sel_v then
      tile_idx := to_integer(delta_u(9 downto 5));
    end if;

    reg_id := std_logic_vector(delta_u(4 downto 2));
    high_v := delta_u(1);

    if per_we = "00" then
      is_rd_v := '1';
    else
      is_rd_v := '0';
    end if;

    if high_v = '1' then
      mask_v    := per_we & "00";
      wdata32_v := per_din & x"0000";
    else
      mask_v    := "00" & per_we;
      wdata32_v := x"0000" & per_din;
    end if;

    bmask_v := expand_mask(mask_v);

    cur_val := (others => '0');

    if sel_v then
      if tx_state_q(tile_idx) = STATE_TX_IDLE then
        tx_idle_b := '1';
      else
        tx_idle_b := '0';
      end if;

      case reg_id is

        when REG_TX_DATA =>

          cur_val := tx_data_q(tile_idx);

        when REG_TX_DEST =>

          cur_val := x"000000" & tx_dest_q(tile_idx);

        when REG_RX_DATA =>

          if rx_valid_q(tile_idx) = '1' then
            cur_val := rx_data_q(tile_idx);
          else
            cur_val := (others => '0');
          end if;

        when REG_RX_SOURCE =>

          cur_val := x"000000" & rx_source_q(tile_idx);

        when REG_STATUS =>

          cur_val := (31 downto 2 => '0') & rx_valid_q(tile_idx) & tx_idle_b;

        when REG_IRQ_ENABLE =>

          cur_val := (31 downto 1 => '0') & irq_enable_q(tile_idx);

        when REG_NODE_INFO =>

          cur_val := t_info & z_info &
                     std_logic_vector(to_unsigned(MESH_Y, 8)) &
                     std_logic_vector(to_unsigned(MESH_X, 8)) &
                     std_logic_vector(to_unsigned(tile_idx, 8));

        when others =>

          cur_val := (others => '0');

      end case;

    end if;

    new_val := (cur_val and not bmask_v) or (wdata32_v and bmask_v);

    -- openMSP430 OR-bus requirement: drive 0x0000 when unselected or writing
    per_dout <= (others => '0');

    if sel_v and is_rd_v = '1' then
      if reg_id = REG_RX_DATA then
        if high_v = '1' then
          per_dout <= rx_high_q(tile_idx);
        else
          per_dout <= cur_val(15 downto 0);
        end if;
      else
        if high_v = '1' then
          per_dout <= cur_val(31 downto 16);
        else
          per_dout <= cur_val(15 downto 0);
        end if;
      end if;
    end if;

    if sel_v then
      acc_sel <= '1';
    else
      acc_sel <= '0';
    end if;

    acc_tile    <= tile_idx;
    acc_reg     <= reg_id;
    acc_high    <= high_v;
    acc_is_read <= is_rd_v;
    acc_cur_val <= cur_val;
    acc_new_val <= new_val;

  end process p_decode_access;

  -- Sequential state update (openMSP430 BackBone + per-tile TX/RX endpoints)
  p_bus_and_tile_registers : process (mclk, puc_rst)
  begin

    if puc_rst = '1' then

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
        rx_high_q(i)    <= (others => '0');

        irq_enable_q(i) <= '0';

      end loop;

    elsif rising_edge(mclk) then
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

      -- 2. Apply BackBone read-pop or write
      if acc_sel = '1' then
        if acc_is_read = '1' then
          if acc_reg = REG_RX_DATA and acc_high = '0' then
            rx_high_q(acc_tile)  <= acc_cur_val(31 downto 16);
            rx_valid_q(acc_tile) <= '0';
          end if;
        else

          case acc_reg is

            when REG_TX_DATA =>

              tx_data_q(acc_tile) <= acc_new_val;

            when REG_TX_DEST =>

              if unsigned(acc_new_val) < to_unsigned(NODES, 32) then
                tx_dest_q(acc_tile) <= acc_new_val(7 downto 0);
              end if;

            when REG_COMMAND =>

              if acc_new_val(0) = '1' and tx_state_q(acc_tile) = STATE_TX_IDLE then
                tx_pkt_dest_q(acc_tile) <= tx_dest_q(acc_tile);
                tx_pkt_data_q(acc_tile) <= tx_data_q(acc_tile);
                tx_state_q(acc_tile)    <= STATE_TX_HEADER;
              end if;

            when REG_IRQ_ENABLE =>

              irq_enable_q(acc_tile) <= acc_new_val(0);

            when others =>

              null;

          end case;

        end if;
      end if;
    end if;

  end process p_bus_and_tile_registers;

end architecture rtl;
