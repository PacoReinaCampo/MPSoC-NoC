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
--              Peripheral-NTM for MPSoC                                      --
--              Neural Turing Machine for MPSoC                               --
--                                                                            --
--------------------------------------------------------------------------------

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_noc_model_pkg.all;

-- Apply directed traffic, contention and reset to the selected NoC fabric.

entity peripheral_noc_traffic is
  generic (
    -- Enable inline data checking when a separate scoreboard is unnecessary.
    CHECK_PAYLOAD : boolean := true
  );
  port (
    -- The final packet index releases the simulation completion check.
    packet_checked : out   natural range 0 to PACKETS'high := 0;
    flit_observed  : out   flit_sample_t
  );
end entity peripheral_noc_traffic;

-- Select a fabric and monitor data and handshake behavior under backpressure.

architecture rtl of peripheral_noc_traffic is

  -- Clock and reset for the selected fabric and its flattened lane interface.
  signal clk       : std_logic                       := '0';
  signal rst       : std_logic                       := '1';
  signal network   : std_logic_vector(1 downto 0)    := (others => '0');
  signal in_flit   : std_logic_vector(1023 downto 0) := (others => '0');
  signal in_last   : std_logic_vector(31 downto 0)   := (others => '0');
  signal in_valid  : std_logic_vector(31 downto 0)   := (others => '0');
  signal in_ready  : std_logic_vector(31 downto 0);
  signal out_flit  : std_logic_vector(1023 downto 0);
  signal out_last  : std_logic_vector(31 downto 0);
  signal out_valid : std_logic_vector(31 downto 0);
  signal out_ready : std_logic_vector(31 downto 0)   := (others => '0');

begin

  clk <= not clk after 5 ns;

  -- Bind the selected topology to the shared lane signals.
  u_dut : entity work.peripheral_template_design
    port map (
      clk       => clk,
      rst       => rst,
      network   => network,
      in_flit   => in_flit,
      in_last   => in_last,
      in_valid  => in_valid,
      in_ready  => in_ready,
      out_flit  => out_flit,
      out_last  => out_last,
      out_valid => out_valid,
      out_ready => out_ready
    );

  -- Drive traffic on falling edges and sample accepted flits on rising edges.
  p_stimulus : process

    -- Inject a packet with input gaps and monitor the selected output under backpressure.

    procedure transfer (
      -- Identify the directed transaction and its expected sequence.
      constant PACKET    : packet_t;
      constant PACKET_ID : positive
    ) is

      -- Compute both lane indices from the node and channel numbers.
      constant SOURCE_LANE      : natural := 2 * PACKET.source + PACKET.channel;
      constant DESTINATION_LANE : natural := 2 * PACKET.destination + PACKET.channel;

      -- Isolate the target lane and track accepted and stalled flits.
      variable mask           : std_logic_vector(31 downto 0);
      variable sent           : natural := 0;
      variable received       : natural := 0;
      variable current        : flit_t;
      variable held           : flit_t;
      variable input_pending  : boolean := false;
      variable output_pending : boolean := false;

    begin

      mask                   := (others => '0');
      mask(DESTINATION_LANE) := '1';

      wait until falling_edge(clk);
      network <= std_logic_vector(to_unsigned(PACKET.network, network'length));
      rst     <= '0';

      for cycle in 0 to 159 loop

        exit when received = PACKET.length;
        current                                                := flit(sent, PACKET, PACKET_ID);
        in_valid(SOURCE_LANE) <= '1' when sent < PACKET.length and (input_pending or cycle mod 4 /= 2) else '0';
        in_flit(32 * SOURCE_LANE + 31 downto 32 * SOURCE_LANE) <= current.data;
        in_last(SOURCE_LANE)                                   <= current.last;
        out_ready                                              <= (others => '1');

        if cycle < PACKET.stall then
          out_ready(DESTINATION_LANE) <= '0';
        end if;

        wait until rising_edge(clk);

        if output_pending then
          -- Backpressure must preserve valid, data and the packet boundary.
          a_output_changed_while_stalled_on_lane : assert out_valid(DESTINATION_LANE) = '1'
            and out_flit(32 * DESTINATION_LANE + 31 downto 32 * DESTINATION_LANE) = held.data
            and out_last(DESTINATION_LANE) = held.last
            report "Output changed while stalled on lane " & integer'image(DESTINATION_LANE) severity failure;
        end if;

        input_pending  := in_valid(SOURCE_LANE) = '1' and in_ready(SOURCE_LANE) = '0';
        output_pending := out_valid(DESTINATION_LANE) = '1' and out_ready(DESTINATION_LANE) = '0';
        held           := (out_flit(32 * DESTINATION_LANE + 31 downto 32 * DESTINATION_LANE),
                            out_last(DESTINATION_LANE));
        -- Exclude all lanes except the requested destination channel.
        a_unexpected_destination_or_virtual_channel_for_packet : assert (out_valid and not mask) = x"00000000"
          report "Unexpected destination or virtual channel for packet " & integer'image(PACKET_ID) &
                 " with valid mask " & to_hstring(out_valid) severity failure;

        if in_valid(SOURCE_LANE) = '1' and in_ready(SOURCE_LANE) = '1' then
          sent := sent + 1;
        end if;

        if out_valid(DESTINATION_LANE) = '1' and out_ready(DESTINATION_LANE) = '1' then
          flit_observed <= (PACKET_ID, PACKET, SOURCE_LANE, DESTINATION_LANE, received, sent,
                             (out_flit(32 * DESTINATION_LANE + 31 downto 32 * DESTINATION_LANE),
                               out_last(DESTINATION_LANE)));
          if CHECK_PAYLOAD then
            current := flit(received, PACKET, PACKET_ID);
            -- Check the payload and the packet boundary together.
            a_wrong_data_or_last_for_packet : assert received < sent
              and out_flit(32 * DESTINATION_LANE + 31 downto 32 * DESTINATION_LANE) = current.data
              and out_last(DESTINATION_LANE) = current.last
              report "Wrong data or last for packet " & integer'image(PACKET_ID) & " flit " & integer'image(received) &
                     " with data " & to_hstring(out_flit(32 * DESTINATION_LANE + 31 downto 32 * DESTINATION_LANE))
              severity failure;
          end if;
          received := received + 1;
        end if;

        wait until falling_edge(clk);

      end loop;

      in_valid  <= (others => '0');
      in_last   <= (others => '0');
      out_ready <= (others => '1');
      -- Require both ends to complete within the cycle budget.
      a_timeout_for_packet : assert sent = PACKET.length and received = PACKET.length
        report "Timeout for packet " & integer'image(PACKET_ID) & " with " & integer'image(received) & " flits received"
        severity failure;

      for cycle in 1 to 8 loop

        wait until rising_edge(clk);
        -- Reject additional outputs during the post-packet guard interval.
        a_duplicate_flit_for_packet : assert out_valid = x"00000000"
          report "Duplicate flit for packet " & integer'image(PACKET_ID) severity failure;

      end loop;

    end procedure transfer;

    -- Compete for two channels and check service under backpressure.

    procedure exercise_contention is

      -- Use three-flit packets targeting node three during arbitration tests.
      constant CONTENDED_PACKET : packet_t := (0, 0, 3, 0, 3, 0);

      -- Track the source holding each virtual channel until its last flit arrives.

      type active_sources_t is array (0 to 1) of integer range -1 to 2;

      -- Track ownership, transfer counts and held data during contention.
      variable active       : active_sources_t       := (others => -1);
      variable sent         : integer_vector(0 to 2) := (others => 0);
      variable received     : integer_vector(0 to 2) := (others => 0);
      variable remaining    : natural                := 18;
      variable stall_cycles : natural                := 0;
      variable lane         : integer;
      variable source       : integer;
      variable flit_index   : integer;
      variable sequence_id  : integer;
      variable stalled      : boolean                := false;
      variable data         : std_logic_vector(31 downto 0);
      variable current      : flit_t;
      variable held         : flit_t;

    begin

      wait until falling_edge(clk);
      rst     <= '0';
      network <= "00";

      for cycle in 0 to 99 loop

        exit when remaining = 0;
        out_ready <= (others => '1');

        if cycle < 8 then
          out_ready(6) <= '0';
        end if;

        if cycle < 4 then
          out_ready(7) <= '0';
        end if;

        for stream in sent'range loop

          lane                                     := 2 * stream + boolean'pos(stream = 2);
          sequence_id                              := 100 + 2 * stream + sent(stream) / 3;
          current                                  := flit(sent(stream) mod 3, CONTENDED_PACKET, sequence_id);
          in_valid(lane) <= '1' when sent(stream) < 6 else '0';
          in_flit(32 * lane + 31 downto 32 * lane) <= current.data;
          in_last(lane)                            <= current.last;

        end loop;

        wait until rising_edge(clk);

        if stalled then
          -- Hold the selected word and boundary flag while lane six is blocked.
          a_contended_output_changed_while_stalled : assert out_valid(6) = '1'
            and out_flit(223 downto 192) = held.data
            and out_last(6) = held.last
            report "Contended output changed while stalled" severity failure;
        end if;

        stalled      := out_valid(6) = '1' and out_ready(6) = '0';
        stall_cycles := stall_cycles + boolean'pos(stalled and out_ready(7) = '1');
        held         := (out_flit(223 downto 192), out_last(6));

        for stream in sent'range loop

          lane := 2 * stream + boolean'pos(stream = 2);

          if in_valid(lane) = '1' and in_ready(lane) = '1' then
            sent(stream) := sent(stream) + 1;
          end if;

        end loop;

        -- Only lanes six and seven may respond, one at a time.
        a_invalid_output_during_contention : assert (out_valid and not x"000000C0") = x"00000000"
          and not is_x(out_valid(7 downto 6)) and out_valid(7 downto 6) /= "11"
          report "Invalid output during contention" severity failure;

        for channel in active'range loop

          lane := 6 + channel;

          if out_valid(lane) = '1' and out_ready(lane) = '1' then
            data   := out_flit(32 * lane + 31 downto 32 * lane);
            source := active(channel);
            if source < 0 then
              -- Only the six contending packet IDs are legal.
              a_unexpected_packet_header_during_contention : assert not is_x(data)
                and unsigned(data(26 downto 0)) >= 100
                and unsigned(data(26 downto 0)) <= 105
                report "Unexpected packet header during contention" severity failure;
              source := (to_integer(unsigned(data(26 downto 0))) - 100) / 2;
              -- The third source alone uses the second virtual channel.
              a_unexpected_virtual_channel_during_contention : assert boolean'pos(source = 2) = channel
                report "Unexpected virtual channel during contention" severity failure;
              active(channel) := source;
            end if;
            flit_index  := received(source) mod 3;
            sequence_id := 100 + 2 * source + received(source) / 3;
            current     := flit(flit_index, CONTENDED_PACKET, sequence_id);
            -- Compare each accepted flit against its source's send history.
            a_incorrect_flit_during_contention_source : assert received(source) < sent(source)
              and data = current.data
              and out_last(lane) = current.last
              report "Incorrect flit during contention, source " & integer'image(source) severity failure;
            received(source) := received(source) + 1;
            remaining        := remaining - 1;
            if current.last = '1' then
              active(channel) := -1;
            end if;
            -- Detect a stream finishing both packets before a competing stream makes progress.
            a_unfair_service_under_contention : assert not ((received(2) = 6 and received(0) + received(1) = 0) or
                        (received(0) + received(1) = 12 and received(2) = 0) or
                        (received(0) = 6 and received(1) = 0) or
                        (received(1) = 6 and received(0) = 0))
              report "Unfair service under contention" severity failure;
          end if;

        end loop;

        wait until falling_edge(clk);

      end loop;

      in_valid <= (others => '0');
      in_last  <= (others => '0');
      -- Require all transfers and at least two cycles of asymmetric backpressure.
      a_incomplete_contention_or_backpressure_coverage : assert remaining = 0 and stall_cycles >= 2
        report "Incomplete contention or backpressure coverage" severity failure;

      for cycle in 1 to 8 loop

        wait until rising_edge(clk);
        -- No contending source should have data left after the drain.
        a_duplicate_flit_after_contention : assert out_valid = x"00000000"
          report "Duplicate flit after contention" severity failure;

      end loop;

    end procedure exercise_contention;

    -- Stall an accepted packet and verify that reset flushes the pending output.

    procedure exercise_reset is

      -- Construct a packet header that will be stalled when reset arrives.
      constant PENDING_PACKET : packet_t := (0, 0, 3, 0, 3, 0);
      constant HEADER         : flit_t   := flit(0, PENDING_PACKET, 106);

      -- Track input acceptance separately from a pending output.
      variable accepted : boolean := false;
      variable buffered : boolean := false;

    begin

      wait until falling_edge(clk);
      in_valid(0)          <= '1';
      in_flit(31 downto 0) <= HEADER.data;
      out_ready            <= (others => '0');

      for cycle in 0 to 29 loop

        exit when buffered;
        wait until rising_edge(clk);
        accepted := accepted or (in_valid(0) = '1' and in_ready(0) = '1');
        buffered := accepted and out_valid(6) = '1';
        wait until falling_edge(clk);

        if accepted then
          in_valid(0) <= '0';
        end if;

      end loop;

      -- Verify that reset will interrupt a buffered transfer.
      a_reset_test_did_not_reach_a_pending_output : assert buffered
        report "Reset test did not reach a pending output" severity failure;
      rst <= '1';

      for cycle in 1 to 2 loop

        wait until rising_edge(clk);

      end loop;

      wait until falling_edge(clk);
      rst       <= '0';
      out_ready <= (others => '1');

      for cycle in 1 to 8 loop

        wait until rising_edge(clk);
        -- Discard the buffered packet on reset.
        a_pre_reset_flit_remained_visible_after_reset : assert out_valid = x"00000000"
          report "Pre-reset flit remained visible after reset" severity failure;

      end loop;

    end procedure exercise_reset;

    -- Visit every source, destination and channel combination on each fabric.

    procedure exercise_routes is

      -- Count the routes exercised across all fabrics.
      variable route_index : natural := 0;

    begin

      for fabric in NODE_COUNTS'range loop

        for source in 0 to NODE_COUNTS(fabric) - 1 loop

          for destination in 0 to NODE_COUNTS(fabric) - 1 loop

            for channel in 0 to 1 loop

              transfer((fabric, source, destination, channel, 1, 0), FIRST_ROUTE_ID + route_index);
              route_index := route_index + 1;

            end loop;

          end loop;

        end loop;

      end loop;

      -- Include both channels for every pair of endpoints.
      a_incomplete_routing_sweep : assert route_index = ROUTE_COUNT
        report "Incomplete routing sweep" severity failure;

    end procedure exercise_routes;

  begin

    for cycle in 1 to 3 loop

      wait until rising_edge(clk);

    end loop;

    exercise_contention;
    exercise_reset;
    exercise_routes;

    for packet_id in PACKETS'range loop

      transfer(PACKETS(packet_id), packet_id);
      packet_checked <= packet_id;

    end loop;

    wait;

  end process p_stimulus;

end architecture rtl;
