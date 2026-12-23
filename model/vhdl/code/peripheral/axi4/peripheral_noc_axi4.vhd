-- Cycle-based 2D mesh with memory-mapped endpoints on AXI4.
-- Each single-flit packet carries a 32-bit payload and source and destination tile IDs.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Model the AXI4 register window and packet movement between mesh tiles.

entity peripheral_noc_axi4 is
  generic (
    -- Mesh extents determine the number of addressable tiles.
    MESH_X    : positive              := 2;
    MESH_Y    : positive              := 2;
    ID_WIDTH  : integer               := 4;
    BASE_ADDR : unsigned(31 downto 0) := x"00000000"
  );
  port (
    -- Clock and reset for this interface.
    aclk    : in    std_logic;
    aresetn : in    std_logic;

    -- Level interrupt from any enabled receive mailbox.
    irq : out   std_logic;

    -- AXI4 write address channel (AW).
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

    -- AXI4 write data channel (W).
    wdata  : in    std_logic_vector(31 downto 0);
    wstrb  : in    std_logic_vector(3 downto 0);
    wlast  : in    std_logic;
    wvalid : in    std_logic;
    wready : out   std_logic;

    -- AXI4 write response channel (B).
    bid    : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    bresp  : out   std_logic_vector(1 downto 0);
    bvalid : out   std_logic;
    bready : in    std_logic;

    -- AXI4 read address channel (AR).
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

    -- AXI4 read data channel (R).
    rid    : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    rdata  : out   std_logic_vector(31 downto 0);
    rresp  : out   std_logic_vector(1 downto 0);
    rlast  : out   std_logic;
    rvalid : out   std_logic;
    rready : in    std_logic
  );
end entity peripheral_noc_axi4;

-- Evaluate one transaction and mesh update from the registered state.

architecture rtl of peripheral_noc_axi4 is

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
  constant AXI_FIXED : integer := 0;
  constant AXI_INCR  : integer := 1;
  constant AXI_WRAP  : integer := 2;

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
    -- AXI4 write burst address, beat counters, ID, and accumulated response.
    aw_active  : integer;
    aw_address : word_t;
    aw_count   : integer;
    aw_left    : integer;
    aw_size    : integer;
    aw_burst   : integer;
    aw_ident   : integer;
    aw_error   : integer;
    aw_bad     : integer;

    -- Buffered AXI4 write-data beat and byte strobes.
    w_pending : integer;
    w_value   : word_t;
    w_mask    : integer;
    w_last    : integer;

    -- Buffered AXI4 write response.
    b_pending : integer;
    b_ident   : integer;
    b_error   : integer;

    -- AXI4 read burst address, beat counters, and ID.
    ar_active  : integer;
    ar_address : word_t;
    ar_count   : integer;
    ar_left    : integer;
    ar_size    : integer;
    ar_burst   : integer;
    ar_ident   : integer;
    ar_bad     : integer;

    -- Buffered AXI4 read response beat.
    r_pending : integer;
    r_value   : word_t;
    r_ident   : integer;
    r_error   : integer;
    r_last    : integer;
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

  -- Check whether the requested burst satisfies the target restrictions.

  function burst_ok (
    -- Transfer address and access attributes.
    addr : word_t;
    count : integer;
    size : integer;
    burst : integer;
    lock_bit : integer
  ) return boolean is

    -- Address increment in bytes for this burst.
    variable step : integer;
    variable low  : integer;

  begin

    if ((lanes(addr, size) = 0) or (lock_bit /= 0) or (burst > 2)) then
      return false;
    end if;

    step := pow2(size);
    low  := field(addr, 0, 12);

    if (burst = AXI_FIXED) then
      return ((count <= 16) and ((low + step) <= 4096));
    end if;

    if (burst = AXI_INCR) then
      return ((low + (count * step)) <= 4096);
    end if;

    return ((count = 2) or (count = 4) or (count = 8) or (count = 16));

  end function;

  -- Compute the next beat address for the requested burst type.

  function burst_next (
    -- Transfer address and access attributes.
    addr : word_t;
    count : integer;
    size : integer;
    burst : integer
  ) return word_t is

    -- Address increment in bytes for this burst.
    variable step : integer;
    variable span : integer;

  begin

    if ((burst = AXI_FIXED) or (size > 2)) then
      return addr;
    end if;

    step := pow2(size);
    span := (count * step);

    if ((burst = AXI_WRAP) and (span > 0)) then
      if (iand(field(addr, 0, 12), (span - 1)) = (span - step)) then
        return (addr - word((span - step)));
      end if;
    end if;

    return (addr + word(step));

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

    s.inputs     := (others => (others => EMPTY_PACKET));
    s.endpoint   := (others => EMPTY_ENDPOINT);
    s.aw_active  := 0;
    s.aw_address := word(0);
    s.aw_count   := 0;
    s.aw_left    := 0;
    s.aw_size    := 0;
    s.aw_burst   := 0;
    s.aw_ident   := 0;
    s.aw_error   := 0;
    s.aw_bad     := 0;
    s.w_pending  := 0;
    s.w_value    := word(0);
    s.w_mask     := 0;
    s.w_last     := 0;
    s.b_pending  := 0;
    s.b_ident    := 0;
    s.b_error    := 0;
    s.ar_active  := 0;
    s.ar_address := word(0);
    s.ar_count   := 0;
    s.ar_left    := 0;
    s.ar_size    := 0;
    s.ar_burst   := 0;
    s.ar_ident   := 0;
    s.ar_bad     := 0;
    s.r_pending  := 0;
    s.r_value    := word(0);
    s.r_ident    := 0;
    s.r_error    := 0;
    s.r_last     := 0;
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
  -- Reject an unsupported id width configuration.
  a_id_width : assert ID_WIDTH >= 1 and ID_WIDTH <= 16
    report "ID_WIDTH must be between 1 and 16" severity failure;

  -- Drive bus and interrupt outputs and compute the next state from the current clock cycle.
  p_next_logic : process (all)

    -- Working copy of the transaction state for this update.
    variable s          : state_t;
    variable res        : result_t;
    variable expected   : integer;
    variable mask       : integer;
    variable p_aresetn  : integer;
    variable p_irq      : integer;
    variable p_awid     : integer;
    variable p_awaddr   : word_t;
    variable p_awlen    : integer;
    variable p_awsize   : integer;
    variable p_awburst  : integer;
    variable p_awlock   : integer;
    variable p_awcache  : integer;
    variable p_awprot   : integer;
    variable p_awqos    : integer;
    variable p_awregion : integer;
    variable p_awvalid  : integer;
    variable p_awready  : integer;
    variable p_wdata    : word_t;
    variable p_wstrb    : integer;
    variable p_wlast    : integer;
    variable p_wvalid   : integer;
    variable p_wready   : integer;
    variable p_bid      : integer;
    variable p_bresp    : integer;
    variable p_bvalid   : integer;
    variable p_bready   : integer;
    variable p_arid     : integer;
    variable p_araddr   : word_t;
    variable p_arlen    : integer;
    variable p_arsize   : integer;
    variable p_arburst  : integer;
    variable p_arlock   : integer;
    variable p_arcache  : integer;
    variable p_arprot   : integer;
    variable p_arqos    : integer;
    variable p_arregion : integer;
    variable p_arvalid  : integer;
    variable p_arready  : integer;
    variable p_rid      : integer;
    variable p_rdata    : word_t;
    variable p_rresp    : integer;
    variable p_rlast    : integer;
    variable p_rvalid   : integer;
    variable p_rready   : integer;

  begin

    p_aresetn  := bit_in(aresetn);
    p_irq      := 0;
    p_awid     := to_integer(unsigned(awid));
    p_awaddr   := unsigned(awaddr);
    p_awlen    := to_integer(unsigned(awlen));
    p_awsize   := to_integer(unsigned(awsize));
    p_awburst  := to_integer(unsigned(awburst));
    p_awlock   := bit_in(awlock);
    p_awcache  := to_integer(unsigned(awcache));
    p_awprot   := to_integer(unsigned(awprot));
    p_awqos    := to_integer(unsigned(awqos));
    p_awregion := to_integer(unsigned(awregion));
    p_awvalid  := bit_in(awvalid);
    p_awready  := 0;
    p_wdata    := unsigned(wdata);
    p_wstrb    := to_integer(unsigned(wstrb));
    p_wlast    := bit_in(wlast);
    p_wvalid   := bit_in(wvalid);
    p_wready   := 0;
    p_bid      := 0;
    p_bresp    := 0;
    p_bvalid   := 0;
    p_bready   := bit_in(bready);
    p_arid     := to_integer(unsigned(arid));
    p_araddr   := unsigned(araddr);
    p_arlen    := to_integer(unsigned(arlen));
    p_arsize   := to_integer(unsigned(arsize));
    p_arburst  := to_integer(unsigned(arburst));
    p_arlock   := bit_in(arlock);
    p_arcache  := to_integer(unsigned(arcache));
    p_arprot   := to_integer(unsigned(arprot));
    p_arqos    := to_integer(unsigned(arqos));
    p_arregion := to_integer(unsigned(arregion));
    p_arvalid  := bit_in(arvalid);
    p_arready  := 0;
    p_rid      := 0;
    p_rdata    := word(0);
    p_rresp    := 0;
    p_rlast    := 0;
    p_rvalid   := 0;
    p_rready   := bit_in(rready);
    s          := q;
    res.data   := word(0);
    res.err    := RESP_OKAY;

    if (p_aresetn = 0) then
      s := reset_state;
    else
      p_irq := boolean'pos(irq_active(s));

      -- Independent address and data buffers feed a register port that gives writes priority.
      -- The model accepts cache, protection, QoS, and region attributes as sideband inputs.
      if ((s.aw_active = 0) and (s.b_pending = 0)) then
        p_awready := 1;
      end if;
      if ((s.w_pending = 0) and (s.b_pending = 0)) then
        p_wready := 1;
      end if;
      if ((s.ar_active = 0) and (s.r_pending = 0)) then
        p_arready := 1;
      end if;

      -- Hold B and R responses until their respective handshakes.
      p_bvalid := s.b_pending;
      p_bid    := s.b_ident;
      p_bresp  := s.b_error;
      p_rvalid := s.r_pending;
      p_rid    := s.r_ident;
      p_rdata  := s.r_value;
      p_rresp  := s.r_error;
      p_rlast  := s.r_last;
      if ((p_bvalid = 1) and (p_bready = 1)) then
        s.b_pending := 0;
      end if;
      if ((p_rvalid = 1) and (p_rready = 1)) then
        s.r_pending := 0;
      end if;

      -- Capture independent AW, W, and AR handshakes.
      if ((p_awready = 1) and (p_awvalid = 1)) then
        s.aw_active  := 1;
        s.aw_address := p_awaddr;
        s.aw_count   := (p_awlen + 1);
        s.aw_left    := s.aw_count;
        s.aw_size    := p_awsize;
        s.aw_burst   := p_awburst;
        s.aw_ident   := p_awid;
        s.aw_error   := RESP_OKAY;
        s.aw_bad     := 0;
        if (not burst_ok(p_awaddr, s.aw_count, p_awsize, p_awburst, p_awlock)) then
          s.aw_bad   := 1;
          s.aw_error := RESP_SLVERR;
        end if;
      end if;
      if ((p_wready = 1) and (p_wvalid = 1)) then
        s.w_pending := 1;
        s.w_value   := p_wdata;
        s.w_mask    := p_wstrb;
        s.w_last    := p_wlast;
      end if;
      if ((p_arready = 1) and (p_arvalid = 1)) then
        s.ar_active  := 1;
        s.ar_address := p_araddr;
        s.ar_count   := (p_arlen + 1);
        s.ar_left    := s.ar_count;
        s.ar_size    := p_arsize;
        s.ar_burst   := p_arburst;
        s.ar_ident   := p_arid;
        s.ar_bad     := 0;
        if (not burst_ok(p_araddr, s.ar_count, p_arsize, p_arburst, p_arlock)) then
          s.ar_bad := 1;
        end if;
      end if;

      -- Service one write beat, checking WLAST and byte strobes before register access.
      if ((s.aw_active = 1) and (s.w_pending = 1)) then
        expected := 0;
        if (s.aw_left = 1) then
          expected := 1;
        end if;
        mask := lanes(s.aw_address, s.aw_size);
        if ((s.w_last /= expected) or (iand(s.w_mask, (15 - mask)) /= 0)) then
          if (s.aw_error < RESP_SLVERR) then
            s.aw_error := RESP_SLVERR;
          end if;
        else
          if (s.aw_bad = 0) then
            access_reg(s, s.aw_address, 1, s.w_value, s.w_mask, res);
            if (res.err > s.aw_error) then
              s.aw_error := res.err;
            end if;
          end if;
        end if;
        s.w_pending := 0;
        s.aw_left   := (s.aw_left - 1);
        if ((expected = 1) or (s.w_last = 1)) then
          s.b_pending := 1;
          s.b_ident   := s.aw_ident;
          s.b_error   := s.aw_error;
          s.aw_active := 0;
        else
          s.aw_address := burst_next(s.aw_address, s.aw_count, s.aw_size, s.aw_burst);
        end if;
      else
        -- Fill a free R response slot when the register port is available.
        if ((s.ar_active = 1) and (s.r_pending = 0)) then
          s.r_value := word(0);
          s.r_error := RESP_SLVERR;
          if (s.ar_bad = 0) then
            access_reg(s, s.ar_address, 0, word(0), lanes(s.ar_address, s.ar_size), res);
            s.r_value := res.data;
            s.r_error := res.err;
          end if;
          s.r_ident   := s.ar_ident;
          s.r_pending := 1;
          s.r_last    := 0;
          s.ar_left   := (s.ar_left - 1);
          if (s.ar_left = 0) then
            s.r_last    := 1;
            s.ar_active := 0;
          else
            s.ar_address := burst_next(s.ar_address, s.ar_count, s.ar_size, s.ar_burst);
          end if;
        end if;
      end if;

      -- Advance the mesh after applying any register access for this cycle.
      tick_mesh(s);
    end if;

    -- Publish the updated state and interface outputs.
    next_state <= s;
    irq        <= bit_out(p_irq);
    awready    <= bit_out(p_awready);
    wready     <= bit_out(p_wready);
    bid        <= std_logic_vector(to_unsigned(p_bid, ID_WIDTH));
    bresp      <= std_logic_vector(to_unsigned(p_bresp, 2));
    bvalid     <= bit_out(p_bvalid);
    arready    <= bit_out(p_arready);
    rid        <= std_logic_vector(to_unsigned(p_rid, ID_WIDTH));
    rdata      <= std_logic_vector(p_rdata);
    rresp      <= std_logic_vector(to_unsigned(p_rresp, 2));
    rlast      <= bit_out(p_rlast);
    rvalid     <= bit_out(p_rvalid);

  end process p_next_logic;

  -- Commit the next state on the clock edge and apply the interface reset.
  p_registers : process (aclk, aresetn)
  begin

    if aresetn = '0' then
      q <= reset_state;
    elsif rising_edge(aclk) then
      q <= next_state;
    end if;

  end process p_registers;

end architecture;
