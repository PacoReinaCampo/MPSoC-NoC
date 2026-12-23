-- TileLink UL bus functional model with a ready/valid command interface.
-- Submit one command at a time. REQ_ADDR is a byte address and REQ_SIZE is log2(bytes).
-- Request and response data are right justified. The model selects the bus byte lanes.
-- Hold REQ_VALID and its payload until REQ_READY. Hold the response until RESP_READY.
-- Response codes: 0 = OK, 1 = invalid command or protocol response, 2 = target error,
-- 3 = AXI decode error. The model waits for bus completion or an explicit reset.
-- The bus pins can connect to the optional reference target included below.
-- TileLink commands generate one A beat and expect one D response.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Drive one bus transfer at a time from the host request and response channels.

entity peripheral_dbg_tl is
  generic (
    -- Set the number of bits in a TileLink source identifier.
    SOURCE_WIDTH : positive := 4
  );
  port (
    -- Clock and reset for this interface.
    clk : in    std_logic;
    rst : in    std_logic;

    -- Host command and response channels.
    req_valid  : in    std_logic;
    req_ready  : out   std_logic;
    req_write  : in    std_logic;
    req_addr   : in    std_logic_vector(31 downto 0);
    req_size   : in    std_logic_vector(1 downto 0);
    req_wdata  : in    std_logic_vector(31 downto 0);
    resp_valid : out   std_logic;
    resp_ready : in    std_logic;
    resp_code  : out   std_logic_vector(1 downto 0);
    resp_rdata : out   std_logic_vector(31 downto 0);
    req_source : in    std_logic_vector(SOURCE_WIDTH - 1 downto 0);

    -- Bus master pins for the selected protocol.
    a_valid   : out   std_logic;
    a_ready   : in    std_logic;
    a_opcode  : out   std_logic_vector(2 downto 0);
    a_param   : out   std_logic_vector(2 downto 0);
    a_size    : out   std_logic_vector(2 downto 0);
    a_source  : out   std_logic_vector(SOURCE_WIDTH - 1 downto 0);
    a_address : out   std_logic_vector(31 downto 0);
    a_mask    : out   std_logic_vector(3 downto 0);
    a_data    : out   std_logic_vector(31 downto 0);
    a_corrupt : out   std_logic;
    d_valid   : in    std_logic;
    d_ready   : out   std_logic;
    d_opcode  : in    std_logic_vector(2 downto 0);
    d_param   : in    std_logic_vector(1 downto 0);
    d_size    : in    std_logic_vector(2 downto 0);
    d_source  : in    std_logic_vector(SOURCE_WIDTH - 1 downto 0);
    d_sink    : in    std_logic;
    d_denied  : in    std_logic;
    d_data    : in    std_logic_vector(31 downto 0);
    d_corrupt : in    std_logic
  );
end entity peripheral_dbg_tl;

-- Latch the command until the bus completes and the host accepts the result.

architecture model of peripheral_dbg_tl is

  -- Response codes distinguish success, protocol errors and target errors.
  constant OKAY         : std_logic_vector(1 downto 0) := "00";
  constant PROTOCOL     : std_logic_vector(1 downto 0) := "01";
  constant TARGET_ERROR : std_logic_vector(1 downto 0) := "10";

  -- Use a 32-bit word for data and address calculations.

  subtype word_t is std_logic_vector(31 downto 0);

  -- One byte enable for each lane of the data word.

  subtype lanes_t is std_logic_vector(3 downto 0);

  -- Track the current bus transaction and its saved fields.

  type state_t is (STATE_IDLE, STATE_RESPONSE, STATE_SEND_A, STATE_WAIT_D);

  -- Current command phase and saved transfer information.
  signal state         : state_t;
  signal address       : std_logic_vector(32 - 1 downto 0);
  signal size_code     : std_logic_vector(2 - 1 downto 0);
  signal payload       : std_logic_vector(32 - 1 downto 0);
  signal strobe        : std_logic_vector(4 - 1 downto 0);
  signal response_code : std_logic_vector(2 - 1 downto 0);
  signal response_data : std_logic_vector(32 - 1 downto 0);
  signal write_request : std_logic;
  signal request_id    : std_logic_vector(SOURCE_WIDTH - 1 downto 0);

  -- Translate the abstract transfer size and byte address to bus byte enables.

  function select_lanes (
    -- Size code and any location fields needed to select bytes.
    size : std_logic_vector(1 downto 0);
    addr : word_t
  ) return lanes_t is

    -- Intermediate values for decoding an accepted register access.
    variable lane : natural := to_integer(unsigned(addr(1 downto 0)));

  begin

    case size is

      when "00" => return std_logic_vector(shift_left(to_unsigned(1, 4), lane));

      when "01" => return std_logic_vector(shift_left(to_unsigned(3, 4), lane));

      when "10" => return "1111";

      when others => return "0000";

    end case;

  end function;

  -- Mask off bytes beyond the requested transfer size.

  function data_mask (
    -- Transfer size encoded as the logarithm of the byte count.
    size : std_logic_vector(1 downto 0)
  ) return word_t is
  begin

    case size is

      when "00" => return x"000000FF";

      when "01" => return x"0000FFFF";

      when others => return x"FFFFFFFF";

    end case;

  end function;

  -- Right-justify the addressed bytes for the host response.

  function unpack_data (
    -- Payload and addressing fields for the transfer.
    data : word_t;
    addr : word_t;
    size : std_logic_vector(1 downto 0)
  ) return word_t is
  begin

    return std_logic_vector(shift_right(unsigned(data), 8 * to_integer(unsigned(addr(1 downto 0)))))
               and data_mask(size);

  end function;

  -- Check transfer size, alignment and write payload before issuing a bus request.

  function valid_command (
    -- Transfer address and access attributes.
    addr : word_t;
    data : word_t;
    size : std_logic_vector(1 downto 0);
    wr : std_logic
  ) return boolean is
  begin

    return size /= "11" and (size /= "01" or addr(0) = '0') and
               (size /= "10" or addr(1 downto 0) = "00") and
               (wr = '0' or (data and not data_mask(size)) = x"00000000");

  end function;

begin

  -- Reject an unsupported source width configuration.
  a_source_width : assert SOURCE_WIDTH >= 1 and SOURCE_WIDTH <= 16
    report "SOURCE_WIDTH must be between 1 and 16" severity failure;

  -- Derive bus outputs from the latched command and the current handshake phase.
  p_drive_bus : process (all)
  begin

    req_ready  <= '0';
    resp_valid <= '0';
    resp_code  <= (others => '0');
    resp_rdata <= (others => '0');
    a_valid    <= '0';
    a_opcode   <= (others => '0');
    a_param    <= (others => '0');
    a_size     <= (others => '0');
    a_source   <= (others => '0');
    a_address  <= (others => '0');
    a_mask     <= (others => '0');
    a_data     <= (others => '0');
    a_corrupt  <= '0';
    d_ready    <= '0';

    if (rst = '0') then

      case state is

        when STATE_IDLE =>

          req_ready <= '1';

        when STATE_RESPONSE =>

          resp_valid <= '1';
          resp_code  <= response_code;
          resp_rdata <= response_data;

        when STATE_SEND_A =>

          a_valid   <= '1';
          a_size    <= '0' & size_code;
          a_source  <= request_id;
          a_address <= address;
          a_mask    <= strobe;
          a_data    <= payload;
          if (write_request = '0') then
            a_opcode <= "100";
          end if;

        when STATE_WAIT_D =>

          d_ready <= '1';

      end case;

    end if;

  end process p_drive_bus;

  -- Latch an accepted command once and retain its response until consumed.
  p_registers : process (clk)
  begin

    if rising_edge(clk) then
      if (rst = '1') then
        state         <= STATE_IDLE;
        address       <= "00000000000000000000000000000000";
        size_code     <= "00";
        payload       <= "00000000000000000000000000000000";
        strobe        <= "0000";
        response_code <= OKAY;
        response_data <= "00000000000000000000000000000000";
        write_request <= '0';
        request_id    <= (others => '0');
      else

        case state is

          when STATE_IDLE =>

            if (req_valid = '1') then
              if valid_command(req_addr, req_wdata, req_size, req_write) then
                address       <= req_addr;
                size_code     <= req_size;
                payload       <= std_logic_vector(shift_left(unsigned(req_wdata),
                                                             8 * to_integer(unsigned(req_addr(1 downto 0)))));
                strobe        <= select_lanes(req_size, req_addr);
                write_request <= req_write;
                request_id    <= req_source;
                state         <= STATE_SEND_A;
              else
                response_code <= PROTOCOL;
                response_data <= (others => '0');
                state         <= STATE_RESPONSE;
              end if;
            end if;

          when STATE_RESPONSE =>

            if (resp_ready = '1') then
              state <= STATE_IDLE;
            end if;

          when STATE_SEND_A =>

            if (a_ready = '1') then
              state <= STATE_WAIT_D;
            end if;

          when STATE_WAIT_D =>

            if (d_valid = '1') then
              if ((d_source /= request_id) or (d_size /= '0' & size_code)
                  or ((write_request = '1') and (d_opcode /= "000")) or ((write_request = '0')
                                                                          and (d_opcode /= "001"))) then
                response_code <= PROTOCOL;
                response_data <= (others => '0');
                state         <= STATE_RESPONSE;
              else
                if ((d_denied = '1') or (d_corrupt = '1')) then
                  response_code <= TARGET_ERROR;
                  response_data <= (others => '0');
                  state         <= STATE_RESPONSE;
                else
                  if (write_request = '1') then
                    response_code <= OKAY;
                    response_data <= (others => '0');
                    state         <= STATE_RESPONSE;
                  else
                    response_code <= OKAY;
                    response_data <= unpack_data(d_data, address, size_code);
                    state         <= STATE_RESPONSE;
                  end if;
                end if;
              end if;
            end if;

        end case;

      end if;
    end if;

  end process p_registers;

end architecture model;

-- Optional TileLink UL reference target for the BFM.
-- The default window contains eight 32-bit registers. Reset clears their contents.
-- The bus address and byte lanes follow the UART slave interface.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Model the memory-mapped reference target, including byte writes and access errors.

entity peripheral_bfm_target_tl is
  generic (
    -- Configure the depth of the reference memory in words.
    DEPTH_WORDS  : positive              := 8;
    SOURCE_WIDTH : integer               := 4;
    BASE_ADDR    : unsigned(31 downto 0) := x"00000000"
  );
  port (
    -- Clock and reset for this interface.
    clk : in    std_logic;
    rst : in    std_logic;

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
end entity peripheral_bfm_target_tl;

-- Decode memory transactions and update the reference register bank.

architecture rtl of peripheral_bfm_target_tl is

  -- Size of the decoded address window in bytes.
  constant WINDOW_SIZE : positive := DEPTH_WORDS * 4;

  -- Response encodings used by the target transaction logic.
  constant RESP_OKAY   : integer := 0;
  constant RESP_SLVERR : integer := 2;
  constant RESP_DECERR : integer := 3;

  -- Bus protocol encodings.
  constant OPCODE_TL_PUT_FULL        : integer := 0;
  constant OPCODE_TL_PUT_PARTIAL     : integer := 1;
  constant OPCODE_TL_GET             : integer := 4;
  constant OPCODE_TL_ACCESS_ACK      : integer := 0;
  constant OPCODE_TL_ACCESS_ACK_DATA : integer := 1;

  -- Use a 32-bit word for data and address calculations.

  subtype word_t is unsigned(31 downto 0);

  -- Index the backing storage in words.

  type ram_t is array (0 to DEPTH_WORDS - 1) of word_t;

  -- Track the current bus transaction and its saved fields.

  type state_t is record
    -- One staged write. A bus adapter commits it only when the transfer completes.
    write_index : integer;
    write_mask  : integer;
    write_data  : word_t;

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

  -- The reference register bank is cleared by the bus clock during reset.
  signal ram : ram_t;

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

  -- Decode byte addresses inside the exact memory window, even for a non-power-of-two depth.
  -- The base-address check prevents address-space wrap in the decoded window.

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

    return to_integer(delta) / 4;

  end function;

  -- Service one read or stage one byte-enabled write to the single memory port.
  -- The bus adapter separately checks protocol-specific alignment and strobes.

  procedure access_ram (
    -- Working copy of the transaction state for this update.
    variable s : inout state_t;
    -- Read the addressed RAM word without modifying the backing array.
    signal contents : in ram_t;
    -- Transfer address and access attributes.
    addr : in word_t;
    wr   : in integer;
    data : in word_t;
    mask : in integer;
    -- Result of the current bus transaction.
    variable result : out result_t
  ) is

    -- Word index within the reference RAM.
    variable index : integer;

  begin

    result := (data => word(0), err => RESP_OKAY);
    index  := decode(addr);

    if index < 0 then
      result.err := RESP_DECERR;
    elsif wr = 0 then
      result.data := contents(index) and byte_mask(mask);
    else
      s.write_index := index;
      s.write_mask  := mask;
      s.write_data  := data;
    end if;

  end procedure;

  -- Build the cleared transaction state used during reset.

  function reset_state return state_t is

    -- Working copy of the transaction state for this update.
    variable s : state_t;

  begin

    s.write_index := 0;
    s.write_mask  := 0;
    s.write_data  := word(0);
    s.d_pending   := 0;
    s.d_op        := 0;
    s.d_sz        := 0;
    s.d_src       := 0;
    s.d_error     := 0;
    s.d_value     := word(0);
    s.d_bad       := 0;
    return s;

  end function;

  -- Current and proposed state of the reference target.
  signal q          : state_t := reset_state;
  signal next_state : state_t := reset_state;

begin

  -- Validate the complete RAM window.
  a_base_alignment : assert BASE_ADDR(1 downto 0) = "00"
    report "BASE_ADDR must be word aligned" severity failure;
  -- Reject an unsupported address window configuration.
  a_address_window : assert BASE_ADDR <= unsigned'(x"FFFFFFFF") - word(WINDOW_SIZE - 1)
    report "RAM window exceeds the address space" severity failure;
  -- Reject an unsupported source width configuration.
  a_source_width : assert SOURCE_WIDTH >= 1 and SOURCE_WIDTH <= 16
    report "SOURCE_WIDTH must be between 1 and 16" severity failure;

  -- Commit only the selected lanes at the clock edge. Read data is captured
  -- by the bus adapter where the protocol requires a buffered response.
  p_memory_write : process (clk)
  begin

    if rising_edge(clk) then
      if rst = '1' then
        ram <= (others => (others => '0'));
      else

        for lane in 0 to 3 loop

          if has(next_state.write_mask, lane) then
            ram(next_state.write_index)(
            8 * lane + 7 downto 8 * lane) <= next_state.write_data(8 * lane + 7 downto 8 * lane);
          end if;

        end loop;

      end if;
    end if;

  end process p_memory_write;

  -- Drive bus outputs and compute the next state from the current clock cycle.
  p_next_logic : process (all)

    -- Working copy of the transaction state for this update.
    variable s           : state_t;
    variable res         : result_t;
    variable mask        : integer;
    variable valid       : boolean;
    variable p_rst       : integer;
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

    p_rst        := bit_in(rst);
    p_a_valid    := bit_in(a_valid);
    p_a_ready    := 0;
    p_a_opcode   := to_integer(unsigned(a_opcode));
    p_a_param    := to_integer(unsigned(a_param));
    p_a_size     := to_integer(unsigned(a_size));
    p_a_source   := to_integer(unsigned(a_source));
    p_a_address  := unsigned(a_address);
    p_a_mask     := to_integer(unsigned(a_mask));
    p_a_data     := unsigned(a_data);
    p_a_corrupt  := bit_in(a_corrupt);
    p_d_valid    := 0;
    p_d_ready    := bit_in(d_ready);
    p_d_opcode   := 0;
    p_d_param    := 0;
    p_d_size     := 0;
    p_d_source   := 0;
    p_d_sink     := 0;
    p_d_denied   := 0;
    p_d_data     := word(0);
    p_d_corrupt  := 0;
    s            := q;
    s.write_mask := 0;
    res.data     := word(0);
    res.err      := RESP_OKAY;

    if (p_rst = 1) then
      s := reset_state;
    else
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
            access_ram(s, ram, p_a_address, 0, word(0), mask, res);
          else
            access_ram(s, ram, p_a_address, 1, p_a_data, p_a_mask, res);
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
    end if;

    -- Publish the updated state and interface outputs.
    next_state <= s;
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
