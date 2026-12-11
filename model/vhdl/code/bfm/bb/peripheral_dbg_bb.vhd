-- BackBone bus functional model with a ready/valid command interface.
-- Submit one command at a time. REQ_ADDR is a byte address and REQ_SIZE is log2(bytes).
-- Request and response data are right justified. The model selects the bus byte lanes.
-- Hold REQ_VALID and its payload until REQ_READY. Hold the response until RESP_READY.
-- Response codes: 0 = OK, 1 = invalid command or protocol response, 2 = target error,
-- 3 = AXI decode error. The model waits for bus completion or an explicit reset.
-- BackBone uses native 16-bit accesses and has no target error signal.
-- Each command runs on the supplied protocol clock.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity peripheral_dbg_bb is
    port (
        mclk : in std_logic;
        puc_rst : in std_logic;

        -- Host command and response channels.
        req_valid : in std_logic;
        req_ready : out std_logic;
        req_write : in std_logic;
        req_addr : in std_logic_vector(31 downto 0);
        req_size : in std_logic_vector(1 downto 0);
        req_wdata : in std_logic_vector(31 downto 0);
        resp_valid : out std_logic;
        resp_ready : in std_logic;
        resp_code : out std_logic_vector(1 downto 0);
        resp_rdata : out std_logic_vector(31 downto 0);

        -- Bus master interface, matching the UART target pinout.
        per_addr : out std_logic_vector(13 downto 0);
        per_en : out std_logic;
        per_we : out std_logic_vector(1 downto 0);
        per_din : out std_logic_vector(15 downto 0);
        per_dout : in std_logic_vector(15 downto 0)
    );
end entity;

architecture model of peripheral_dbg_bb is
    subtype word_t is std_logic_vector(31 downto 0);
    subtype lanes_t is std_logic_vector(3 downto 0);
    constant OKAY : std_logic_vector(1 downto 0) := "00";
    constant PROTOCOL : std_logic_vector(1 downto 0) := "01";
    constant TARGET_ERROR : std_logic_vector(1 downto 0) := "10";
    type state_t is (IDLE, RESPONSE, LOW_HALF, HIGH_HALF);
    signal state : state_t;
    signal address : std_logic_vector(32-1 downto 0);
    signal size_code : std_logic_vector(2-1 downto 0);
    signal payload : std_logic_vector(32-1 downto 0);
    signal strobe : std_logic_vector(4-1 downto 0);
    signal response_code : std_logic_vector(2-1 downto 0);
    signal response_data : std_logic_vector(32-1 downto 0);
    signal write_request : std_logic;
    signal low_data : std_logic_vector(16-1 downto 0);

    -- Translate the abstract transfer size and byte address to bus byte enables.
    function select_lanes(size : std_logic_vector(1 downto 0); addr : word_t) return lanes_t is
        variable lane : natural := to_integer(unsigned(addr(1 downto 0)));
    begin
        case size is
            when "00" => return std_logic_vector(shift_left(to_unsigned(1, 4), lane));
            when "01" => return std_logic_vector(shift_left(to_unsigned(3, 4), lane));
            when "10" => return "1111";
            when others => return "0000";
        end case;
    end function;

    function data_mask(size : std_logic_vector(1 downto 0)) return word_t is
    begin
        case size is
            when "00" => return x"000000FF";
            when "01" => return x"0000FFFF";
            when others => return x"FFFFFFFF";
        end case;
    end function;

    function unpack_data(data, addr : word_t; size : std_logic_vector(1 downto 0)) return word_t is
    begin
        return std_logic_vector(shift_right(unsigned(data), 8 * to_integer(unsigned(addr(1 downto 0)))))
               and data_mask(size);
    end function;

    function valid_command(addr, data : word_t; size : std_logic_vector(1 downto 0);
                           wr : std_logic) return boolean is
    begin
        return size /= "11" and (size /= "01" or addr(0) = '0') and
               (size /= "10" or addr(1 downto 0) = "00") and
               (wr = '0' or (data and not data_mask(size)) = x"00000000");
    end function;

begin

    -- Derive bus outputs from the latched command and the current handshake phase.
    drive_bus : process(all)
    begin
        req_ready <= '0';
        resp_valid <= '0';
        resp_code <= (others => '0');
        resp_rdata <= (others => '0');
        per_addr <= (others => '0');
        per_en <= '0';
        per_we <= (others => '0');
        per_din <= (others => '0');

        if (puc_rst = '0') then
            case state is
                when IDLE =>
                    req_ready <= '1';
                when RESPONSE =>
                    resp_valid <= '1';
                    resp_code <= response_code;
                    resp_rdata <= response_data;
                when LOW_HALF | HIGH_HALF =>
                    per_en <= '1';
                    if (state = LOW_HALF) then
                        per_addr <= address(14 downto 2) & '0';
                        per_din <= payload(15 downto 0);
                        if (write_request = '1') then
                            per_we <= strobe(1 downto 0);
                        end if;
                    else
                        per_addr <= address(14 downto 2) & '1';
                        per_din <= payload(31 downto 16);
                        if (write_request = '1') then
                            per_we <= strobe(3 downto 2);
                        end if;
                    end if;
            end case;
        end if;
    end process;

    -- Latch an accepted command once and retain its response until consumed.
    registers : process(mclk)
    begin
        if rising_edge(mclk) then
            if (puc_rst = '1') then
                state <= IDLE;
                address <= "00000000000000000000000000000000";
                size_code <= "00";
                payload <= "00000000000000000000000000000000";
                strobe <= "0000";
                response_code <= OKAY;
                response_data <= "00000000000000000000000000000000";
                write_request <= '0';
                low_data <= "0000000000000000";
            else
                case state is
                    when IDLE =>
                        if (req_valid = '1') then
                            if (valid_command(req_addr, req_wdata, req_size, req_write)
                                and (req_addr(31 downto 15) = "00000000000000000")) then
                                address <= req_addr;
                                size_code <= req_size;
                                payload <= std_logic_vector(shift_left(unsigned(req_wdata),
                                    8 * to_integer(unsigned(req_addr(1 downto 0)))));
                                strobe <= select_lanes(req_size, req_addr);
                                write_request <= req_write;
                                low_data <= "0000000000000000";
                                if (req_addr(1) = '1') then
                                    state <= HIGH_HALF;
                                else
                                    state <= LOW_HALF;
                                end if;
                            else
                                response_code <= PROTOCOL;
                                response_data <= (others => '0');
                                state <= RESPONSE;
                            end if;
                        end if;
                    when RESPONSE =>
                        if (resp_ready = '1') then
                            state <= IDLE;
                        end if;
                    when LOW_HALF =>
                        -- Split a 32-bit command into consecutive native halfword cycles.
                        if (strobe(3 downto 2) /= "00") then
                            low_data <= per_dout;
                            state <= HIGH_HALF;
                        else
                            if (write_request = '1') then
                                response_code <= OKAY;
                                response_data <= (others => '0');
                                state <= RESPONSE;
                            else
                                response_code <= OKAY;
                                response_data <= unpack_data(x"0000" & per_dout, address, size_code);
                                state <= RESPONSE;
                            end if;
                        end if;
                    when HIGH_HALF =>
                        if (write_request = '1') then
                            response_code <= OKAY;
                            response_data <= (others => '0');
                            state <= RESPONSE;
                        else
                            response_code <= OKAY;
                            response_data <= unpack_data(per_dout & low_data, address, size_code);
                            state <= RESPONSE;
                        end if;
                end case;
            end if;
        end if;
    end process;
end architecture model;

-- Optional BackBone reference target for the BFM.
-- The default window contains eight 32-bit registers. Reset clears their contents.
-- The bus address and byte lanes follow the UART slave interface.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity peripheral_bfm_target_bb is
  generic (
    DEPTH_WORDS        : positive              := 8;
    BASE_ADDR     : unsigned(31 downto 0) := x"00000180"
  );
  port (
    mclk     : in  std_logic;
    puc_rst  : in  std_logic;

    -- BackBone bus interface.
    per_addr : in  std_logic_vector(13 downto 0);
    per_en   : in  std_logic;
    per_we   : in  std_logic_vector(1 downto 0);
    per_din  : in  std_logic_vector(15 downto 0);
    per_dout : out std_logic_vector(15 downto 0)
  );
end entity;

architecture rtl of peripheral_bfm_target_bb is
  subtype word_t is unsigned(31 downto 0);
  type ram_t is array (0 to DEPTH_WORDS - 1) of word_t;
  constant WINDOW_SIZE : positive := DEPTH_WORDS * 4;

  constant RESP_OKAY   : integer := 0;
  constant RESP_SLVERR : integer := 2;
  constant RESP_DECERR : integer := 3;

  type state_t is record
    -- One staged write. A bus adapter commits it only when the transfer completes.
    write_index : integer;
    write_mask  : integer;
    write_data  : word_t;

  end record;

  type result_t is record
    data : word_t;
    err  : integer;
  end record;

  -- The reference register bank is cleared by the bus clock during reset.
  signal ram : ram_t;

  function word(n : integer) return word_t is
  begin
    return to_unsigned(n, 32);
  end function;

  function shl(v : word_t; n : integer) return word_t is
  begin
    return shift_left(v, n);
  end function;

  function pow2(n : integer) return integer is
  begin
    return to_integer(shift_left(to_unsigned(1, 32), n));
  end function;

  function field(v : word_t; lo, width : integer) return integer is
  begin
    return to_integer(shift_right(v, lo) and to_unsigned(pow2(width) - 1, 32));
  end function;

  function bitval(n, k : integer) return integer is
  begin
    return to_integer(shift_right(to_unsigned(n, 32), k) and to_unsigned(1, 32));
  end function;

  function has(n, k : integer) return boolean is
  begin
    return bitval(n, k) = 1;
  end function;

  function byte_mask(m : integer) return word_t is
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

  function bit_in(v : std_logic) return integer is
  begin
    if v = '1' then
      return 1;
    end if;
    return 0;
  end function;

  function bit_out(v : integer) return std_logic is
  begin
    if v /= 0 then
      return '1';
    end if;
    return '0';
  end function;

  -- Decode byte addresses inside the exact memory window, even for a non-power-of-two depth.
  -- The base-address check prevents address-space wrap in the decoded window.
  function decode(addr : word_t) return integer is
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
  procedure access_ram(
    variable s : inout state_t;
    signal contents : in ram_t;
    addr : in word_t;
    wr : in integer;
    data : in word_t;
    mask : in integer;
    variable result : out result_t
  ) is
    variable index : integer;
  begin
    result := (data => word(0), err => RESP_OKAY);
    index := decode(addr);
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

  function reset_state return state_t is
    variable s : state_t;
  begin
    s.write_index := 0;
    s.write_mask  := 0;
    s.write_data  := word(0);
    return s;
  end function;

  signal q, next_state : state_t := reset_state;
begin

  -- Validate the complete RAM window.
  assert BASE_ADDR(1 downto 0) = "00"
    report "BASE_ADDR must be word aligned" severity failure;
  assert BASE_ADDR <= unsigned'(x"FFFFFFFF") - word(WINDOW_SIZE - 1)
    report "RAM window exceeds the address space" severity failure;
  assert resize(BASE_ADDR, 33) + to_unsigned(WINDOW_SIZE, 33) <= to_unsigned(32768, 33)
    report "RAM window exceeds the BackBone address space" severity failure;

  -- Commit only the selected lanes at the clock edge. Read data is captured
  -- by the bus adapter where the protocol requires a buffered response.
  memory_write : process(mclk)
  begin
    if rising_edge(mclk) then
      if puc_rst = '1' then
        ram <= (others => (others => '0'));
      else
        for lane in 0 to 3 loop
          if has(next_state.write_mask, lane) then
            ram(next_state.write_index)(8 * lane + 7 downto 8 * lane) <=
              next_state.write_data(8 * lane + 7 downto 8 * lane);
          end if;
        end loop;
      end if;
    end if;
  end process;

  -- Drive bus outputs and compute the next state from the current clock cycle.
  next_logic : process(all)
    variable s          : state_t;
    variable res        : result_t;
    variable addr       : word_t;
    variable high       : integer;
    variable p_puc_rst  : integer;
    variable p_per_addr : integer;
    variable p_per_en   : integer;
    variable p_per_we   : integer;
    variable p_per_din  : integer;
    variable p_per_dout : integer;
  begin
    p_puc_rst  := bit_in(puc_rst);
    p_per_addr := to_integer(unsigned(per_addr));
    p_per_en   := bit_in(per_en);
    p_per_we   := to_integer(unsigned(per_we));
    p_per_din  := to_integer(unsigned(per_din));
    p_per_dout := 0;
    s          := q;
    s.write_mask := 0;
    res.data   := word(0);
    res.err    := RESP_OKAY;
    if (p_puc_rst = 1) then
      s := reset_state;
    else

      -- BackBone addresses 16-bit words. Unselected devices drive zero.
      -- The word-address LSB selects the low or high half of the RAM word.
      if p_per_en = 1 then
        addr := shl(word(p_per_addr), 1);
        high := field(addr, 1, 1);
        if p_per_we = 0 then
          access_ram(s, ram, addr, 0, word(0), 3 * pow2(2 * high), res);
          p_per_dout := field(res.data, 16 * high, 16);
        else
          -- The native interface has no error response; unmapped writes are ignored.
          access_ram(s, ram, addr, 1, shl(word(p_per_din), 16 * high),
                     p_per_we * pow2(2 * high), res);
        end if;
      end if;
    end if;

    -- Publish the updated state and interface outputs.
    next_state <= s;
    per_dout   <= std_logic_vector(to_unsigned(p_per_dout, 16));
  end process;

  -- Commit the next state on the clock edge and apply the interface reset.
  registers : process(mclk, puc_rst)
  begin
    if puc_rst = '1' then
      q <= reset_state;
    elsif rising_edge(mclk) then
      q <= next_state;
    end if;
  end process;
end architecture;
