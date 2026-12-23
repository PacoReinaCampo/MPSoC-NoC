-- APB4 bus functional model with a ready/valid command interface.
-- Submit one command at a time. REQ_ADDR is a byte address and REQ_SIZE is log2(bytes).
-- Request and response data are right justified. The model selects the bus byte lanes.
-- Hold REQ_VALID and its payload until REQ_READY. Hold the response until RESP_READY.
-- Response codes: 0 = OK, 1 = invalid command or protocol response, 2 = target error,
-- 3 = AXI decode error. The model waits for bus completion or an explicit reset.
-- The bus pins can connect to the optional reference target included below.
-- Each command runs on the supplied protocol clock.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Drive one bus transfer at a time from the host request and response channels.

entity peripheral_dbg_apb4 is
  port (
    -- Clock and reset for this interface.
    pclk    : in    std_logic;
    presetn : in    std_logic;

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

    -- Bus master pins for the selected protocol.
    psel    : out   std_logic;
    penable : out   std_logic;
    paddr   : out   std_logic_vector(31 downto 0);
    pwrite  : out   std_logic;
    pprot   : out   std_logic_vector(2 downto 0);
    pwdata  : out   std_logic_vector(31 downto 0);
    pstrb   : out   std_logic_vector(3 downto 0);
    prdata  : in    std_logic_vector(31 downto 0);
    pready  : in    std_logic;
    pslverr : in    std_logic
  );
end entity peripheral_dbg_apb4;

-- Latch the command until the bus completes and the host accepts the result.

architecture model of peripheral_dbg_apb4 is

  -- Response codes distinguish success, protocol errors and target errors.
  constant OKAY         : std_logic_vector(1 downto 0) := "00";
  constant PROTOCOL     : std_logic_vector(1 downto 0) := "01";
  constant TARGET_ERROR : std_logic_vector(1 downto 0) := "10";

  -- Use a 32-bit word for data and address calculations.

  subtype word_t is std_logic_vector(31 downto 0);

  -- One byte enable for each lane of the data word.

  subtype lanes_t is std_logic_vector(3 downto 0);

  -- Track the current bus transaction and its saved fields.

  type state_t is (STATE_IDLE, STATE_RESPONSE, STATE_SETUP, STATE_ACCESS_PHASE);

  -- Current command phase and saved transfer information.
  signal state         : state_t;
  signal address       : std_logic_vector(32 - 1 downto 0);
  signal size_code     : std_logic_vector(2 - 1 downto 0);
  signal payload       : std_logic_vector(32 - 1 downto 0);
  signal strobe        : std_logic_vector(4 - 1 downto 0);
  signal response_code : std_logic_vector(2 - 1 downto 0);
  signal response_data : std_logic_vector(32 - 1 downto 0);
  signal write_request : std_logic;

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

  -- Derive bus outputs from the latched command and the current handshake phase.
  p_drive_bus : process (all)
  begin

    req_ready  <= '0';
    resp_valid <= '0';
    resp_code  <= (others => '0');
    resp_rdata <= (others => '0');
    psel       <= '0';
    penable    <= '0';
    paddr      <= (others => '0');
    pwrite     <= '0';
    pprot      <= (others => '0');
    pwdata     <= (others => '0');
    pstrb      <= (others => '0');

    if (presetn = '1') then

      case state is

        when STATE_IDLE =>

          req_ready <= '1';

        when STATE_RESPONSE =>

          resp_valid <= '1';
          resp_code  <= response_code;
          resp_rdata <= response_data;

        when STATE_SETUP | STATE_ACCESS_PHASE =>

          psel   <= '1';
          paddr  <= address(31 downto 2) & "00";
          pwrite <= write_request;
          pwdata <= payload;
          if (state = STATE_ACCESS_PHASE) then
            penable <= '1';
          end if;
          if (write_request = '1') then
            pstrb <= strobe;
          end if;

      end case;

    end if;

  end process p_drive_bus;

  -- Latch an accepted command once and retain its response until consumed.
  p_registers : process (pclk)
  begin

    if rising_edge(pclk) then
      if (presetn = '0') then
        state         <= STATE_IDLE;
        address       <= "00000000000000000000000000000000";
        size_code     <= "00";
        payload       <= "00000000000000000000000000000000";
        strobe        <= "0000";
        response_code <= OKAY;
        response_data <= "00000000000000000000000000000000";
        write_request <= '0';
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
                state         <= STATE_SETUP;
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

          when STATE_SETUP =>

            state <= STATE_ACCESS_PHASE;

          when STATE_ACCESS_PHASE =>

            if (pready = '1') then
              if (pslverr = '1') then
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
                  response_data <= unpack_data(prdata, address, size_code);
                  state         <= STATE_RESPONSE;
                end if;
              end if;
            end if;

        end case;

      end if;
    end if;

  end process p_registers;

end architecture model;

-- Optional APB4 reference target for the BFM.
-- The default window contains eight 32-bit registers. Reset clears their contents.
-- The bus address and byte lanes follow the UART slave interface.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Model the memory-mapped reference target, including byte writes and access errors.

entity peripheral_bfm_target_apb4 is
  generic (
    -- Configure the depth of the reference memory in words.
    DEPTH_WORDS : positive              := 8;
    BASE_ADDR   : unsigned(31 downto 0) := x"00000000"
  );
  port (
    -- Clock and reset for this interface.
    pclk    : in    std_logic;
    presetn : in    std_logic;

    -- APB4 bus interface.
    psel    : in    std_logic;
    penable : in    std_logic;
    paddr   : in    std_logic_vector(31 downto 0);
    pwrite  : in    std_logic;
    pprot   : in    std_logic_vector(2 downto 0);
    pwdata  : in    std_logic_vector(31 downto 0);
    pstrb   : in    std_logic_vector(3 downto 0);
    prdata  : out   std_logic_vector(31 downto 0);
    pready  : out   std_logic;
    pslverr : out   std_logic
  );
end entity peripheral_bfm_target_apb4;

-- Decode memory transactions and update the reference register bank.

architecture rtl of peripheral_bfm_target_apb4 is

  -- Size of the decoded address window in bytes.
  constant WINDOW_SIZE : positive := DEPTH_WORDS * 4;

  -- Response encodings used by the target transaction logic.
  constant RESP_OKAY   : integer := 0;
  constant RESP_SLVERR : integer := 2;
  constant RESP_DECERR : integer := 3;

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
    -- Saved APB4 setup phase and byte strobes.
    setup   : integer;
    address : word_t;
    wr      : integer;
    value   : word_t;
    mask    : integer;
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
    s.setup       := 0;
    s.address     := word(0);
    s.wr          := 0;
    s.value       := word(0);
    s.mask        := 0;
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

  -- Commit only the selected lanes at the clock edge. Read data is captured
  -- by the bus adapter where the protocol requires a buffered response.
  p_memory_write : process (pclk)
  begin

    if rising_edge(pclk) then
      if presetn = '0' then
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
    variable s         : state_t;
    variable res       : result_t;
    variable mask      : integer;
    variable p_presetn : integer;
    variable p_psel    : integer;
    variable p_penable : integer;
    variable p_paddr   : word_t;
    variable p_pwrite  : integer;
    variable p_pprot   : integer;
    variable p_pwdata  : word_t;
    variable p_pstrb   : integer;
    variable p_prdata  : word_t;
    variable p_pready  : integer;
    variable p_pslverr : integer;

  begin

    p_presetn    := bit_in(presetn);
    p_psel       := bit_in(psel);
    p_penable    := bit_in(penable);
    p_paddr      := unsigned(paddr);
    p_pwrite     := bit_in(pwrite);
    p_pprot      := to_integer(unsigned(pprot));
    p_pwdata     := unsigned(pwdata);
    p_pstrb      := to_integer(unsigned(pstrb));
    p_prdata     := word(0);
    p_pready     := 0;
    p_pslverr    := 0;
    s            := q;
    s.write_mask := 0;
    res.data     := word(0);
    res.err      := RESP_OKAY;

    if (p_presetn = 0) then
      s := reset_state;
    else
      -- Capture SETUP and commit only in the ACCESS phase.
      -- PPROT is accepted without enforcing an access policy.
      if (p_psel = 0) then
        s.setup := 0;
      else
        if (p_penable = 0) then
          s.setup   := 1;
          s.address := p_paddr;
          s.wr      := p_pwrite;
          s.value   := p_pwdata;
          s.mask    := p_pstrb;
        else
          -- Complete ACCESS from the saved SETUP values and return any access error.
          p_pready := 1;
          if ((s.setup = 0) or (lanes(s.address, 2) = 0)) then
            p_pslverr := 1;
          else
            mask := s.mask;
            if (s.wr = 0) then
              mask := 15;
            end if;
            access_ram(s, ram, s.address, s.wr, s.value, mask, res);
            p_prdata := res.data;
            if (res.err /= RESP_OKAY) then
              p_pslverr := 1;
            end if;
          end if;
          s.setup := 0;
        end if;
      end if;
    end if;

    -- Publish the updated state and interface outputs.
    next_state <= s;
    prdata     <= std_logic_vector(p_prdata);
    pready     <= bit_out(p_pready);
    pslverr    <= bit_out(p_pslverr);

  end process p_next_logic;

  -- Commit the next state on the clock edge and apply the interface reset.
  p_registers : process (pclk, presetn)
  begin

    if presetn = '0' then
      q <= reset_state;
    elsif rising_edge(pclk) then
      q <= next_state;
    end if;

  end process p_registers;

end architecture;
