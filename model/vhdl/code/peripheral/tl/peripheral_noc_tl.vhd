-- Cycle-based 2D mesh with memory-mapped endpoints on TileLink UL.
-- Each single-flit packet carries a 32-bit payload and source and destination tile IDs.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Model the TL register window and packet movement between mesh tiles.

entity peripheral_noc_tl is
  generic (
    -- Mesh extents determine the number of addressable tiles.
    MESH_X       : positive              := 2;
    MESH_Y       : positive              := 2;
    SOURCE_WIDTH : integer               := 4;
    BASE_ADDR    : unsigned(31 downto 0) := x"00000000"
  );
  port (
    -- Clock and reset for this interface.
    clk : in    std_logic;
    rst : in    std_logic;

    -- Level interrupt from any enabled receive mailbox.
    irq : out   std_logic;

    -- TileLink request channel (A).
    a_valid   : in    std_logic;
    a_ready   : out   std_logic;
    a_opcode  : in    std_logic_vector(2 downto 0);
    a_param   : in    std_logic_vector(2 downto 0);
    a_size    : in    std_logic_vector(2 downto 0);
    a_source  : in    std_logic_vector(SOURCE_WIDTH - 1 downto 0);
    a_address : in    std_logic_vector(31 downto 0);
    a_mask    : in    std_logic_vector(3 downto 0);
    a_data    : in    std_logic_vector(31 downto 0);
    a_corrupt : in    std_logic;

    -- TileLink response channel (D).
    d_valid   : out   std_logic;
    d_ready   : in    std_logic;
    d_opcode  : out   std_logic_vector(2 downto 0);
    d_param   : out   std_logic_vector(1 downto 0);
    d_size    : out   std_logic_vector(2 downto 0);
    d_source  : out   std_logic_vector(SOURCE_WIDTH - 1 downto 0);
    d_sink    : out   std_logic;
    d_denied  : out   std_logic;
    d_data    : out   std_logic_vector(31 downto 0);
    d_corrupt : out   std_logic
  );
end entity peripheral_noc_tl;

-- Evaluate one transaction and mesh update from the registered state.

architecture rtl of peripheral_noc_tl is

  -- Tile count and byte span of the register window.
  constant NODES       : positive := MESH_X * MESH_Y;
  constant TILE_STRIDE : positive := 32;
  constant WINDOW_SIZE : positive := NODES * TILE_STRIDE;

  -- Each tile occupies 32 bytes at BASE_ADDR + 32 * (x + y * MESH_X).
  -- Write TX_DATA and TX_DEST, then write one to COMMAND bit 0 to inject.
  -- Poll STATUS or enable the receive interrupt. Read RX_SOURCE before RX_DATA.
  -- An invalid destination or a command issued while TX is busy is rejected.
  constant REG_TX_DATA    : integer := 0;  -- R/W: staged 32-bit payload.
  constant REG_TX_DEST    : integer := 4;  -- R/W: destination tile number.
  constant REG_COMMAND    : integer := 8;  -- W: bit 0 injects; reads return zero.
  constant REG_RX_DATA    : integer := 12; -- R: consumes the receive mailbox.
  constant REG_RX_SOURCE  : integer := 16; -- R: source tile of the last arrival.
  constant REG_STATUS     : integer := 20; -- R: bit 0 TX ready, bit 1 RX valid.
  constant REG_IRQ_ENABLE : integer := 24; -- R/W: bit 0 enables RX valid interrupt.
  constant REG_NODE_INFO  : integer := 28; -- R: tile, X size, Y size in bytes 0, 1, 2.

  constant RESP_OKAY   : integer := 0;
  constant RESP_SLVERR : integer := 2;
  constant RESP_DECERR : integer := 3;

  -- One input slot per direction of travel, plus a local injection slot.
  constant LOCAL : integer := 0;
  constant EAST  : integer := 1;
  constant WEST  : integer := 2;
  constant NORTH : integer := 3;
  constant SOUTH : integer := 4;
  constant PORTS : integer := 5;

  -- Bus protocol encodings.
  constant OPCODE_TL_PUT_FULL        : integer := 0;
  constant OPCODE_TL_PUT_PARTIAL     : integer := 1;
  constant OPCODE_TL_GET             : integer := 4;
  constant OPCODE_TL_ACCESS_ACK      : integer := 0;
  constant OPCODE_TL_ACCESS_ACK_DATA : integer := 1;

  -- Use a 32-bit word for data and address calculations.

  subtype word_t is unsigned(31 downto 0);

  -- Keep source, destination and payload together while routing.

  type packet_t is record
    -- A valid packet carries the source, destination and payload together.
    valid       : boolean;
    source      : natural range 0 to NODES - 1;
    destination : natural range 0 to NODES - 1;
    data        : word_t;
  end record;

  -- Combine transmit staging and the receive mailbox for one tile.

  type endpoint_t is record
    -- Per-tile transmit staging, arbitration and receive mailbox state.
    tx_data     : word_t;
    tx_dest     : natural range 0 to NODES - 1;
    irq_enable  : boolean;
    grant_start : natural range 0 to PORTS - 1;
    rx          : packet_t;
  end record;

  -- Reset values for the packet and endpoint records.
  constant EMPTY_PACKET   : packet_t   := (false, 0, 0, (others => '0'));
  constant EMPTY_ENDPOINT : endpoint_t := (tx_data => (others => '0'), tx_dest => 0, irq_enable => false, grant_start => 0, rx => EMPTY_PACKET);

  -- Hold an incoming packet for each tile and direction.

  type input_array_t is array (0 to NODES - 1, 0 to PORTS - 1) of packet_t;

  -- Allocate one endpoint record per tile.

  type endpoint_array_t is array (0 to NODES - 1) of endpoint_t;

  -- Group all registered mesh and bus state for a cycle update.

  type state_t is record
    -- Packet slots and endpoint registers indexed by tile.
    inputs   : input_array_t;
    endpoint : endpoint_array_t;

    -- Transaction state for the bus interface.
    -- Buffered TileLink D-channel response.
    d_pending : integer;
    d_op      : integer;
    d_sz      : integer;
    d_src     : integer;
    d_error   : integer;
    d_value   : word_t;
    d_bad     : integer;
  end record;

  -- Return read data together with the response code.

  type result_t is record
    -- Returned word and completion status for a bus access.
    data : word_t;
    err  : integer;
  end record;

  -- Convert an integer to the model word width.

  function word (
    -- Integer value to represent as a 32-bit word.
    n : integer
  ) return word_t is
  begin

    return to_unsigned(n, 32);

  end function;

  -- Shift a word left by a bit count.

  function shl (
    -- Value to convert or manipulate.
    v : word_t;
    n : integer
  ) return word_t is
  begin

    return shift_left(v, n);

  end function;

  -- Construct a power of two by shifting the low bit.

  function pow2 (
    -- Shift count for the single set bit.
    n : integer
  ) return integer is
  begin

    return to_integer(shift_left(to_unsigned(1, 32), n));

  end function;

  -- Extract a contiguous unsigned field by bit position and width.

  function field (
    -- Value to convert or manipulate.
    v : word_t;
    lo : integer;
    width : integer
  ) return integer is
  begin

    return to_integer(shift_right(v, lo) and to_unsigned(pow2(width) - 1, 32));

  end function;

  -- Return the selected integer bit as zero or one.

  function bitval (
    -- Integer operand and any selected bit position.
    n : integer;
    k : integer
  ) return integer is
  begin

    return to_integer(shift_right(to_unsigned(n, 32), k) and to_unsigned(1, 32));

  end function;

  -- Test whether the selected integer bit is set.

  function has (
    -- Integer operand and any selected bit position.
    n : integer;
    k : integer
  ) return boolean is
  begin

    return bitval(n, k) = 1;

  end function;

  -- Expand each byte enable into eight mask bits.

  function byte_mask (
    -- One enable bit per byte lane.
    m : integer
  ) return word_t is

    -- Accumulate the expanded byte mask one lane at a time.
    variable v : word_t;

  begin

    v := word(0);

    for k in 0 to 4 - 1 loop

      if has(m, k) then
        v := (v or shl(word(255), (8 * k)));
      end if;

    end loop;

    return v;

  end function;

  -- Apply a bitwise AND to two integer operands.

  function iand (
    -- Operands and selection inputs.
    a : integer;
    b : integer
  ) return integer is
  begin

    return to_integer(to_unsigned(a, 32) and to_unsigned(b, 32));

  end function;

  -- Decode aligned byte enables, returning zero for an invalid access.

  function lanes (
    -- Transfer address and access attributes.
    addr : word_t;
    size : integer
  ) return integer is

    -- Byte offset and transfer length within the word.
    variable lo : integer;
    variable n  : integer;

  begin

    if ((size < 0) or (size > 2)) then
      return 0;
    end if;

    lo := field(addr, 0, 2);
    n  := pow2(size);

    if (iand(lo, (n - 1)) /= 0) then
      return 0;
    end if;

    return ((pow2(n) - 1) * pow2(lo));

  end function;

  -- Map an asserted logic level to integer one.

  function bit_in (
    -- Logic level to sample.
    v : std_logic
  ) return integer is
  begin

    if v = '1' then
      return 1;
    end if;

    return 0;

  end function;

  -- Drive a high logic level for a nonzero value.

  function bit_out (
    -- Integer value to test for zero.
    v : integer
  ) return std_logic is
  begin

    if v /= 0 then
      return '1';
    end if;

    return '0';

  end function;

  -- Return a byte displacement only for addresses inside the complete tile window.

  function decode (
    -- Byte address on the bus.
    addr : word_t
  ) return integer is

    -- Offset from the configured base address.
    variable delta : word_t;

  begin

    delta := addr - BASE_ADDR;

    if delta >= word(WINDOW_SIZE) then
      return -1;
    end if;

    return to_integer(delta);

  end function;

  -- Check all receive mailboxes for an enabled interrupt.

  function irq_active (
    -- Snapshot of all tile mailboxes.
    s : state_t
  ) return boolean is
  begin

    for tile in 0 to NODES - 1 loop

      if s.endpoint(tile).irq_enable and s.endpoint(tile).rx.valid then
        return true;
      end if;

    end loop;

    return false;

  end function;

  -- Inspect a register without consuming a receive mailbox.

  function peek_reg (
    -- Transaction state and register selection.
    s : state_t;
    tile : integer;
    addr : integer
  ) return word_t is

    -- Intermediate values for decoding an accepted register access.
    variable value : word_t;

  begin

    case addr is

      when REG_TX_DATA =>

        return s.endpoint(tile).tx_data;

      when REG_TX_DEST =>

        return word(s.endpoint(tile).tx_dest);

      when REG_RX_DATA =>

        if s.endpoint(tile).rx.valid then
          return s.endpoint(tile).rx.data;
        end if;

        return word(0);

      when REG_RX_SOURCE =>

        return word(s.endpoint(tile).rx.source);

      when REG_STATUS =>

        value := word(0);

        if not s.inputs(tile, LOCAL).valid then
          value(0) := '1';
        end if;

        if s.endpoint(tile).rx.valid then
          value(1) := '1';
        end if;

        return value;

      when REG_IRQ_ENABLE =>

        return word(boolean'pos(s.endpoint(tile).irq_enable));

      when REG_NODE_INFO =>

        return word(tile + MESH_X * 256 + MESH_Y * 65536);

      when others =>

        return word(0);

    end case;

  end function;

  -- Apply one register access. Rejected writes leave the endpoint unchanged.

  procedure access_reg (
    -- Working copy of the transaction state for this update.
    variable s : inout state_t;
    -- Transfer address and access attributes.
    addr : in word_t;
    wr   : in integer;
    data : in word_t;
    mask : in integer;
    -- Result of the current bus transaction.
    variable result : out result_t
  ) is

    -- Offset from the configured base address.
    variable delta   : integer;
    variable tile    : integer;
    variable offset  : integer;
    variable enabled : word_t;
    variable value   : word_t;

  begin

    result := (data => word(0), err => RESP_OKAY);
    delta  := decode(addr);

    if delta < 0 then
      result.err := RESP_DECERR;
      return;
    end if;

    tile    := delta / TILE_STRIDE;
    offset  := ((delta mod TILE_STRIDE) / 4) * 4;
    enabled := byte_mask(mask);

    if wr = 0 then
      result.data := peek_reg(s, tile, offset) and enabled;
      if offset = REG_RX_DATA and mask /= 0 then
        s.endpoint(tile).rx.valid := false;
      end if;
      return;
    end if;

    if mask = 0 then
      return;
    end if;

    value := (peek_reg(s, tile, offset) and not enabled) or (data and enabled);

    case offset is

      when REG_TX_DATA =>

        s.endpoint(tile).tx_data := value;

      when REG_TX_DEST =>

        if value >= word(NODES) then
          result.err := RESP_SLVERR;
        else
          s.endpoint(tile).tx_dest := to_integer(value);
        end if;

      when REG_COMMAND =>

        if value(0) = '1' then
          if s.inputs(tile, LOCAL).valid then
            result.err := RESP_SLVERR;
          else
            s.inputs(tile, LOCAL) := (valid => true, source => tile,
                                       destination => s.endpoint(tile).tx_dest, data => s.endpoint(tile).tx_data);
          end if;
        end if;

      when REG_IRQ_ENABLE =>

        s.endpoint(tile).irq_enable := value(0) = '1';

      when others =>

        result.err := RESP_SLVERR;

    end case;

  end procedure;

  -- Route in X before Y. North increases Y in the mesh coordinate system.

  function route (
    -- Source and destination tile indices.
    tile : integer;
    destination : integer
  ) return integer is
  begin

    if (destination mod MESH_X) > (tile mod MESH_X) then return EAST; end if;

    if (destination mod MESH_X) < (tile mod MESH_X) then return WEST; end if;

    if destination > tile then return NORTH; end if;

    if destination < tile then return SOUTH; end if;

    return LOCAL;

  end function;

  -- Each router grants at most one eligible input per cycle in round-robin order.
  -- Read slot availability after MMIO and before routing so a packet moves at most one hop.

  procedure tick_mesh (
    -- Update the packet slots and endpoints in place.
    variable s : inout state_t
  ) is

    -- Snapshot of packet and endpoint state before routing this cycle.
    variable current   : state_t;
    variable port_id   : integer;
    variable direction : integer;
    variable neighbor  : integer;
    variable packet    : packet_t;
    variable granted   : boolean;

  begin

    current := s;

    for tile in 0 to NODES - 1 loop

      granted := false;

      for choice in 0 to PORTS - 1 loop

        port_id := (current.endpoint(tile).grant_start + choice) mod PORTS;
        packet  := current.inputs(tile, port_id);

        if not granted and packet.valid then
          direction := route(tile, packet.destination);

          case direction is

            when EAST => neighbor := tile + 1;

            when WEST => neighbor := tile - 1;

            when NORTH => neighbor := tile + MESH_X;

            when SOUTH => neighbor := tile - MESH_X;

            when others => neighbor := tile;

          end case;

          -- Each direction slot has exactly one upstream writer.
          if direction = LOCAL then
            if not current.endpoint(tile).rx.valid then
              s.endpoint(tile).rx := packet;
              granted             := true;
            end if;
          elsif not current.inputs(neighbor, direction).valid then
            s.inputs(neighbor, direction) := packet;
            granted                       := true;
          end if;
          if granted then
            s.inputs(tile, port_id).valid := false;
            s.endpoint(tile).grant_start  := (port_id + 1) mod PORTS;
          end if;
        end if;

      end loop;

    end loop;

  end procedure;

  -- Build the cleared transaction state used during reset.

  function reset_state return state_t is

    -- Working copy of the transaction state for this update.
    variable s : state_t;

  begin

    s.inputs    := (others => (others => EMPTY_PACKET));
    s.endpoint  := (others => EMPTY_ENDPOINT);
    s.d_pending := 0;
    s.d_op      := 0;
    s.d_sz      := 0;
    s.d_src     := 0;
    s.d_error   := 0;
    s.d_value   := word(0);
    s.d_bad     := 0;
    return s;

  end function;

  -- Current and proposed state of the reference target.
  signal q          : state_t := reset_state;
  signal next_state : state_t := reset_state;

begin

  -- Validate the mesh geometry and the complete MMIO window.
  a_mesh_bounds : assert MESH_X >= 1 and MESH_X <= 16 and MESH_Y >= 1 and MESH_Y <= 16
    report "Mesh dimensions must be between 1 and 16" severity failure;
  -- Reject an unsupported base alignment configuration.
  a_base_alignment : assert BASE_ADDR(1 downto 0) = "00"
    report "BASE_ADDR must be word aligned" severity failure;
  -- Reject an unsupported address window configuration.
  a_address_window : assert BASE_ADDR <= unsigned'(x"FFFFFFFF") - word(WINDOW_SIZE - 1)
    report "Mesh register window exceeds the address space" severity failure;
  -- Reject an unsupported source width configuration.
  a_source_width : assert SOURCE_WIDTH >= 1 and SOURCE_WIDTH <= 16
    report "SOURCE_WIDTH must be between 1 and 16" severity failure;

  -- Drive bus and interrupt outputs and compute the next state from the current clock cycle.
  p_next_logic : process (all)

    -- Working copy of the transaction state for this update.
    variable s           : state_t;
    variable res         : result_t;
    variable mask        : integer;
    variable valid       : boolean;
    variable p_rst       : integer;
    variable p_irq       : integer;
    variable p_a_valid   : integer;
    variable p_a_ready   : integer;
    variable p_a_opcode  : integer;
    variable p_a_param   : integer;
    variable p_a_size    : integer;
    variable p_a_source  : integer;
    variable p_a_address : word_t;
    variable p_a_mask    : integer;
    variable p_a_data    : word_t;
    variable p_a_corrupt : integer;
    variable p_d_valid   : integer;
    variable p_d_ready   : integer;
    variable p_d_opcode  : integer;
    variable p_d_param   : integer;
    variable p_d_size    : integer;
    variable p_d_source  : integer;
    variable p_d_sink    : integer;
    variable p_d_denied  : integer;
    variable p_d_data    : word_t;
    variable p_d_corrupt : integer;

  begin

    p_rst       := bit_in(rst);
    p_irq       := 0;
    p_a_valid   := bit_in(a_valid);
    p_a_ready   := 0;
    p_a_opcode  := to_integer(unsigned(a_opcode));
    p_a_param   := to_integer(unsigned(a_param));
    p_a_size    := to_integer(unsigned(a_size));
    p_a_source  := to_integer(unsigned(a_source));
    p_a_address := unsigned(a_address);
    p_a_mask    := to_integer(unsigned(a_mask));
    p_a_data    := unsigned(a_data);
    p_a_corrupt := bit_in(a_corrupt);
    p_d_valid   := 0;
    p_d_ready   := bit_in(d_ready);
    p_d_opcode  := 0;
    p_d_param   := 0;
    p_d_size    := 0;
    p_d_source  := 0;
    p_d_sink    := 0;
    p_d_denied  := 0;
    p_d_data    := word(0);
    p_d_corrupt := 0;
    s           := q;
    res.data    := word(0);
    res.err     := RESP_OKAY;

    if (p_rst = 1) then
      s := reset_state;
    else
      p_irq := boolean'pos(irq_active(s));

      -- Buffer one D-channel response and keep it stable under backpressure.
      if (s.d_pending = 0) then
        p_a_ready := 1;
      end if;
      p_d_valid   := s.d_pending;
      p_d_opcode  := s.d_op;
      p_d_size    := s.d_sz;
      p_d_source  := s.d_src;
      p_d_denied  := s.d_error;
      p_d_data    := s.d_value;
      p_d_corrupt := s.d_bad;
      if ((p_d_valid = 1) and (p_d_ready = 1)) then
        s.d_pending := 0;
      end if;

      -- Check request opcode, size, alignment, byte mask, and integrity before access.
      if ((p_a_valid = 1) and (p_a_ready = 1)) then
        mask   := lanes(p_a_address, p_a_size);
        valid  := ((mask /= 0) and (p_a_param = 0) and (p_a_corrupt = 0));
        s.d_op := OPCODE_TL_ACCESS_ACK;
        if (p_a_opcode = OPCODE_TL_GET) then
          s.d_op := OPCODE_TL_ACCESS_ACK_DATA;
        end if;
        if ((p_a_opcode = OPCODE_TL_GET) or (p_a_opcode = OPCODE_TL_PUT_FULL)) then
          if (p_a_mask /= mask) then
            valid := false;
          end if;
        else
          if (p_a_opcode = OPCODE_TL_PUT_PARTIAL) then
            if (iand(p_a_mask, (15 - mask)) /= 0) then
              valid := false;
            end if;
          else
            valid := false;
          end if;
        end if;
        res.err  := RESP_SLVERR;
        res.data := word(0);
        if valid then
          if (p_a_opcode = OPCODE_TL_GET) then
            access_reg(s, p_a_address, 0, word(0), mask, res);
          else
            access_reg(s, p_a_address, 1, p_a_data, p_a_mask, res);
          end if;
        end if;

        -- Save the response and mark failed GET data as corrupt.
        s.d_pending := 1;
        s.d_sz      := p_a_size;
        s.d_src     := p_a_source;
        s.d_value   := res.data;
        s.d_error   := 0;
        s.d_bad     := 0;
        if (res.err /= RESP_OKAY) then
          s.d_error := 1;
          if (p_a_opcode = OPCODE_TL_GET) then
            s.d_bad := 1;
          end if;
        end if;
      end if;

      -- Advance the mesh after applying any register access for this cycle.
      tick_mesh(s);
    end if;

    -- Publish the updated state and interface outputs.
    next_state <= s;
    irq        <= bit_out(p_irq);
    a_ready    <= bit_out(p_a_ready);
    d_valid    <= bit_out(p_d_valid);
    d_opcode   <= std_logic_vector(to_unsigned(p_d_opcode, 3));
    d_param    <= std_logic_vector(to_unsigned(p_d_param, 2));
    d_size     <= std_logic_vector(to_unsigned(p_d_size, 3));
    d_source   <= std_logic_vector(to_unsigned(p_d_source, SOURCE_WIDTH));
    d_sink     <= bit_out(p_d_sink);
    d_denied   <= bit_out(p_d_denied);
    d_data     <= std_logic_vector(p_d_data);
    d_corrupt  <= bit_out(p_d_corrupt);

  end process p_next_logic;

  -- Commit the next state on the clock edge and apply the interface reset.
  p_registers : process (clk, rst)
  begin

    if rst = '1' then
      q <= reset_state;
    elsif rising_edge(clk) then
      q <= next_state;
    end if;

  end process p_registers;

end architecture;
