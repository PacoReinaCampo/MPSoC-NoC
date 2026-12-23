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
  use work.peripheral_noc_model_pkg.all;

-- Track completed packets from the traffic generator.

entity peripheral_types_model is
  port (
    -- The final packet index releases the simulation completion check.
    packet_checked : out   natural range 0 to PACKETS'high
  );
end entity peripheral_types_model;

-- Observe traffic and release the completion count after checking the route sweep.

architecture rtl of peripheral_types_model is

  -- Completion index and most recently observed output flit.
  signal completed : natural range 0 to PACKETS'high;
  signal observed  : flit_sample_t;

begin

  -- Generate transfers and expose accepted output flits.
  u_traffic : entity work.peripheral_noc_traffic
    generic map (CHECK_PAYLOAD => false)
    port map (
      packet_checked => completed,
      flit_observed  => observed
    );

  -- Reconstruct expected flits and record each completed route.
  p_scoreboard : process

    -- Track covered routes and the next expected flit in the current packet.
    variable routes     : route_hits_t := (others => false);
    variable packet_id  : natural      := 0;
    variable next_index : natural      := 0;
    variable expected   : flit_t;

  begin

    loop

      wait on observed, completed;

      if observed'event and observed.packet_id /= 0 then
        if observed.packet_id /= packet_id then
          -- Do not change packet IDs before the preceding last flit.
          a_previous_packet_complete : assert next_index = 0
            report "Incomplete typed packet" severity failure;
          packet_id := observed.packet_id;
        end if;
        -- Match the next expected beat without overtaking the producer.
        a_out_of_order_typed_flit : assert observed.flit_index = next_index and next_index < observed.sent
          report "Out-of-order typed flit" severity failure;
        -- The destination selects a pair of lanes and the channel selects one of them.
        a_incorrect_typed_route : assert
          observed.output_lane = 2 * observed.request.destination + observed.request.channel
          report "Incorrect typed route" severity failure;
        expected := flit(next_index, observed.request, packet_id);
        -- Check the payload and the packet boundary together.
        a_wrong_data_or_last_for_packet : assert observed.payload = expected
          report "Wrong data or last for packet " & integer'image(packet_id) &
                 " flit " & integer'image(next_index) severity failure;
        if expected.last = '1' then
          if packet_id >= FIRST_ROUTE_ID then
            routes(route_bin(observed)) := true;
          end if;
          next_index := 0;
        else
          next_index := next_index + 1;
        end if;
      end if;

      exit when completed = PACKETS'high;

    end loop;

    -- Require the last packet to finish on a flit boundary.
    a_final_packet_complete : assert next_index = 0
      report "Incomplete typed packet" severity failure;

    for index in routes'range loop

      -- Every route must complete at least one delivery.
      a_missing_typed_route : assert routes(index)
        report "Missing typed route " & integer'image(index) severity failure;

    end loop;

    packet_checked <= completed;
    wait;

  end process p_scoreboard;

end architecture rtl;
