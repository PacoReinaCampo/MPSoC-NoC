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

entity peripheral_noc_traffic is
  generic (check_payload : boolean := true);
  port (
    packet_checked : out natural range 0 to packets'high := 0;
    flit_observed  : out flit_sample_t
    );
end peripheral_noc_traffic;

architecture rtl of peripheral_noc_traffic is

  signal clk       : std_logic := '0';
  signal rst       : std_logic := '1';
  signal network   : std_logic_vector(1 downto 0) := (others => '0');
  signal in_flit   : std_logic_vector(1023 downto 0) := (others => '0');
  signal in_last   : std_logic_vector(31 downto 0) := (others => '0');
  signal in_valid  : std_logic_vector(31 downto 0) := (others => '0');
  signal in_ready  : std_logic_vector(31 downto 0);
  signal out_flit  : std_logic_vector(1023 downto 0);
  signal out_last  : std_logic_vector(31 downto 0);
  signal out_valid : std_logic_vector(31 downto 0);
  signal out_ready : std_logic_vector(31 downto 0) := (others => '0');

begin
  clk <= not clk after 5 ns;

  dut : entity work.peripheral_template_design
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

  stimulus : process
    procedure transfer(packet : packet_t; packet_id : positive) is
      constant source_lane      : natural := 2*packet.source+packet.channel;
      constant destination_lane : natural := 2*packet.destination+packet.channel;
      variable mask             : std_logic_vector(31 downto 0);
      variable sent, received   : natural := 0;
      variable current, held    : flit_t;
      variable input_pending, output_pending : boolean := false;
    begin
      mask := (others => '0');
      mask(destination_lane) := '1';

      wait until falling_edge(clk);
      network <= std_logic_vector(to_unsigned(packet.network, network'length));
      rst <= '0';

      for cycle in 0 to 159 loop
        exit when received = packet.length;
        current := flit(sent, packet, packet_id);
        in_valid(source_lane) <= '1' when sent < packet.length and (input_pending or cycle mod 4 /= 2) else '0';
        in_flit(32*source_lane+31 downto 32*source_lane) <= current.data;
        in_last(source_lane) <= current.last;
        out_ready <= (others => '1');
        if cycle < packet.stall then
          out_ready(destination_lane) <= '0';
        end if;

        wait until rising_edge(clk);
        if output_pending then
          assert out_valid(destination_lane) = '1'
            and out_flit(32*destination_lane+31 downto 32*destination_lane) = held.data
            and out_last(destination_lane) = held.last
            report "Output changed while stalled on lane " & integer'image(destination_lane) severity failure;
        end if;
        input_pending := in_valid(source_lane) = '1' and in_ready(source_lane) = '0';
        output_pending := out_valid(destination_lane) = '1' and out_ready(destination_lane) = '0';
        held := (out_flit(32*destination_lane+31 downto 32*destination_lane), out_last(destination_lane));
        assert (out_valid and not mask) = x"00000000"
          report "Unexpected destination or virtual channel for packet " & integer'image(packet_id) &
                 " with valid mask " & to_hstring(out_valid) severity failure;

        if in_valid(source_lane) = '1' and in_ready(source_lane) = '1' then
          sent := sent+1;
        end if;

        if out_valid(destination_lane) = '1' and out_ready(destination_lane) = '1' then
          flit_observed <= (packet_id, packet, source_lane, destination_lane, received, sent,
                            (out_flit(32*destination_lane+31 downto 32*destination_lane), out_last(destination_lane)));
          if check_payload then
            current := flit(received, packet, packet_id);
            assert received < sent and out_flit(32*destination_lane+31 downto 32*destination_lane) = current.data
              and out_last(destination_lane) = current.last
              report "Wrong data or last for packet " & integer'image(packet_id) & " flit " & integer'image(received) &
                     " with data " & to_hstring(out_flit(32*destination_lane+31 downto 32*destination_lane)) severity failure;
          end if;
          received := received+1;
        end if;

        wait until falling_edge(clk);
      end loop;

      in_valid <= (others => '0');
      in_last <= (others => '0');
      out_ready <= (others => '1');
      assert sent = packet.length and received = packet.length
        report "Timeout for packet " & integer'image(packet_id) & " with " & integer'image(received) & " flits received" severity failure;

      for cycle in 1 to 8 loop
        wait until rising_edge(clk);
        assert out_valid = x"00000000"
          report "Duplicate flit for packet " & integer'image(packet_id) severity failure;
      end loop;
    end procedure;

    procedure exercise_contention is
      type active_sources_t is array (0 to 1) of integer range -1 to 2;
      variable active           : active_sources_t := (others => -1);
      variable sent, received   : integer_vector(0 to 2) := (others => 0);
      variable remaining        : natural := 18;
      variable stall_cycles     : natural := 0;
      variable lane, source, flit_index, sequence_id : integer;
      variable stalled          : boolean := false;
      variable data             : std_logic_vector(31 downto 0);
      variable current, held    : flit_t;
      constant contended_packet : packet_t := (0, 0, 3, 0, 3, 0);
    begin
      wait until falling_edge(clk);
      rst <= '0';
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
          lane := 2*stream + boolean'pos(stream = 2);
          sequence_id := 100 + 2*stream + sent(stream)/3;
          current := flit(sent(stream) mod 3, contended_packet, sequence_id);
          in_valid(lane) <= '1' when sent(stream) < 6 else '0';
          in_flit(32*lane+31 downto 32*lane) <= current.data;
          in_last(lane) <= current.last;
        end loop;

        wait until rising_edge(clk);
        if stalled then
          assert out_valid(6) = '1' and out_flit(223 downto 192) = held.data and out_last(6) = held.last
            report "Contended output changed while stalled" severity failure;
        end if;
        stalled := out_valid(6) = '1' and out_ready(6) = '0';
        stall_cycles := stall_cycles + boolean'pos(stalled and out_ready(7) = '1');
        held := (out_flit(223 downto 192), out_last(6));

        for stream in sent'range loop
          lane := 2*stream + boolean'pos(stream = 2);
          if in_valid(lane) = '1' and in_ready(lane) = '1' then
            sent(stream) := sent(stream) + 1;
          end if;
        end loop;

        assert (out_valid and not x"000000C0") = x"00000000"
          and not is_x(out_valid(7 downto 6)) and out_valid(7 downto 6) /= "11"
          report "Invalid output during contention" severity failure;
        for channel in active'range loop
          lane := 6 + channel;
          if out_valid(lane) = '1' and out_ready(lane) = '1' then
            data := out_flit(32*lane+31 downto 32*lane);
            source := active(channel);
            if source < 0 then
              assert not is_x(data) and unsigned(data(26 downto 0)) >= 100 and unsigned(data(26 downto 0)) <= 105
                report "Unexpected packet header during contention" severity failure;
              source := (to_integer(unsigned(data(26 downto 0)))-100)/2;
              assert boolean'pos(source = 2) = channel
                report "Unexpected virtual channel during contention" severity failure;
              active(channel) := source;
            end if;
            flit_index := received(source) mod 3;
            sequence_id := 100 + 2*source + received(source)/3;
            current := flit(flit_index, contended_packet, sequence_id);
            assert received(source) < sent(source) and data = current.data and out_last(lane) = current.last
              report "Incorrect flit during contention, source " & integer'image(source) severity failure;
            received(source) := received(source) + 1;
            remaining := remaining - 1;
            if current.last = '1' then
              active(channel) := -1;
            end if;
            assert not ((received(2) = 6 and received(0)+received(1) = 0) or
                        (received(0)+received(1) = 12 and received(2) = 0) or
                        (received(0) = 6 and received(1) = 0) or
                        (received(1) = 6 and received(0) = 0))
              report "Unfair service under contention" severity failure;
          end if;
        end loop;
        wait until falling_edge(clk);
      end loop;
      in_valid <= (others => '0');
      in_last <= (others => '0');
      assert remaining = 0 and stall_cycles >= 2
        report "Incomplete contention or backpressure coverage" severity failure;
      for cycle in 1 to 8 loop
        wait until rising_edge(clk);
        assert out_valid = x"00000000" report "Duplicate flit after contention" severity failure;
      end loop;
    end procedure;

    procedure exercise_reset is
      variable accepted, buffered : boolean := false;
      constant pending_packet : packet_t := (0, 0, 3, 0, 3, 0);
      constant header : flit_t := flit(0, pending_packet, 106);
    begin
      wait until falling_edge(clk);
      in_valid(0) <= '1';
      in_flit(31 downto 0) <= header.data;
      out_ready <= (others => '0');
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
      assert buffered report "Reset test did not reach a pending output" severity failure;
      rst <= '1';
      for cycle in 1 to 2 loop
        wait until rising_edge(clk);
      end loop;
      wait until falling_edge(clk);
      rst <= '0';
      out_ready <= (others => '1');
      for cycle in 1 to 8 loop
        wait until rising_edge(clk);
        assert out_valid = x"00000000" report "Pre-reset flit remained visible after reset" severity failure;
      end loop;
    end procedure;

    procedure exercise_routes is
      variable route_index : natural := 0;
    begin
      for fabric in node_counts'range loop
        for source in 0 to node_counts(fabric)-1 loop
          for destination in 0 to node_counts(fabric)-1 loop
            for channel in 0 to 1 loop
              transfer((fabric, source, destination, channel, 1, 0), first_route_id+route_index);
              route_index := route_index + 1;
            end loop;
          end loop;
        end loop;
      end loop;
      assert route_index = route_count report "Incomplete routing sweep" severity failure;
    end procedure;
  begin
    for cycle in 1 to 3 loop
      wait until rising_edge(clk);
    end loop;

    exercise_contention;
    exercise_reset;
    exercise_routes;
    for packet_id in packets'range loop
      transfer(packets(packet_id), packet_id);
      packet_checked <= packet_id;
    end loop;
    wait;
  end process;
end rtl;
