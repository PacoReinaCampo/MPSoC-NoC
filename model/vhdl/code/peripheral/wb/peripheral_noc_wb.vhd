-- Cycle-based 2D mesh with memory-mapped endpoints on Wishbone.
-- Each single-flit packet carries a 32-bit payload and source and destination tile IDs.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Model the WB register window and packet movement between mesh tiles.

entity peripheral_noc_wb is
  generic (
    -- Mesh extents determine the number of addressable tiles.
    MESH_X             : positive              := 2;
    MESH_Y             : positive              := 2;
    WB_WORD_ADDRESSING : integer               := 0;
    BASE_ADDR          : unsigned(31 downto 0) := x"00000000"
  );
  port (
    -- Clock and reset for this interface.
    clk_i : in    std_logic;
    rst_i : in    std_logic;

    -- Level interrupt from any enabled receive mailbox.
    irq : out   std_logic;

    -- Wishbone bus interface.
    adr_i : in    std_logic_vector(31 downto 0);
    dat_i : in    std_logic_vector(31 downto 0);
    sel_i : in    std_logic_vector(3 downto 0);
    we_i  : in    std_logic;
    cyc_i : in    std_logic;
    stb_i : in    std_logic;
    dat_o : out   std_logic_vector(31 downto 0);
    ack_o : out   std_logic;
    err_o : out   std_logic
  );
end entity peripheral_noc_wb;

-- Evaluate one transaction and mesh update from the registered state.

architecture rtl of peripheral_noc_wb is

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

    s.inputs   := (others => (others => EMPTY_PACKET));
    s.endpoint := (others => EMPTY_ENDPOINT);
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
  -- Reject an unsupported word addressing configuration.
  a_word_addressing : assert WB_WORD_ADDRESSING = 0 or WB_WORD_ADDRESSING = 1
    report "WB_WORD_ADDRESSING must be 0 or 1" severity failure;

  -- Drive bus and interrupt outputs and compute the next state from the current clock cycle.
  p_next_logic : process (all)

    -- Working copy of the transaction state for this update.
    variable s       : state_t;
    variable res     : result_t;
    variable addr    : word_t;
    variable valid   : boolean;
    variable p_rst_i : integer;
    variable p_irq   : integer;
    variable p_adr_i : word_t;
    variable p_dat_i : word_t;
    variable p_sel_i : integer;
    variable p_we_i  : integer;
    variable p_cyc_i : integer;
    variable p_stb_i : integer;
    variable p_dat_o : word_t;
    variable p_ack_o : integer;
    variable p_err_o : integer;

  begin

    p_rst_i  := bit_in(rst_i);
    p_irq    := 0;
    p_adr_i  := unsigned(adr_i);
    p_dat_i  := unsigned(dat_i);
    p_sel_i  := to_integer(unsigned(sel_i));
    p_we_i   := bit_in(we_i);
    p_cyc_i  := bit_in(cyc_i);
    p_stb_i  := bit_in(stb_i);
    p_dat_o  := word(0);
    p_ack_o  := 0;
    p_err_o  := 0;
    s        := q;
    res.data := word(0);
    res.err  := RESP_OKAY;

    if (p_rst_i = 1) then
      s := reset_state;
    else
      p_irq := boolean'pos(irq_active(s));

      -- Classic Wishbone: ACK or ERR terminates the selected transfer at the edge.
      if ((p_cyc_i = 1) and (p_stb_i = 1)) then
        addr     := p_adr_i;
        res.err  := RESP_SLVERR;
        res.data := word(0);
        valid    := true;
        -- Convert a word address to bytes and reject overflow.
        if (WB_WORD_ADDRESSING = 1) then
          if (field(addr, 30, 2) /= 0) then
            valid := false;
          end if;
          addr := shl(addr, 2);
        end if;
        if (valid and (lanes(addr, 2) /= 0)) then
          access_reg(s, addr, p_we_i, p_dat_i, p_sel_i, res);
        end if;
        p_dat_o := res.data;
        if (res.err = RESP_OKAY) then
          p_ack_o := 1;
        else
          p_err_o := 1;
        end if;
      end if;

      -- Advance the mesh after applying any register access for this cycle.
      tick_mesh(s);
    end if;

    -- Publish the updated state and interface outputs.
    next_state <= s;
    irq        <= bit_out(p_irq);
    dat_o      <= std_logic_vector(p_dat_o);
    ack_o      <= bit_out(p_ack_o);
    err_o      <= bit_out(p_err_o);

  end process p_next_logic;

  -- Commit the next state on the clock edge and apply the interface reset.
  p_registers : process (clk_i)
  begin

    if rising_edge(clk_i) then
      if rst_i = '1' then q <= reset_state;
      else q <= next_state; end if;
    end if;

  end process p_registers;

end architecture;
