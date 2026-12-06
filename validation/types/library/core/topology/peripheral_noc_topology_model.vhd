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

entity peripheral_types_model is
  port (
    packet_checked : out natural range 0 to packets'high
    );
end peripheral_types_model;

architecture rtl of peripheral_types_model is
  signal completed : natural range 0 to packets'high;
  signal observed : flit_sample_t;
begin
  traffic : entity work.peripheral_noc_traffic
    generic map (check_payload => false)
    port map (packet_checked => completed, flit_observed => observed);

  scoreboard : process
    variable routes : route_hits_t := (others => false);
    variable packet_id, next_index : natural := 0;
    variable expected : flit_t;
  begin
    loop
      wait on observed, completed;
      if observed'event and observed.packet_id /= 0 then
        if observed.packet_id /= packet_id then
          assert next_index = 0 report "Incomplete typed packet" severity failure;
          packet_id := observed.packet_id;
        end if;
        assert observed.flit_index = next_index and next_index < observed.sent
          report "Out-of-order typed flit" severity failure;
        assert observed.output_lane = 2*observed.request.destination + observed.request.channel
          report "Incorrect typed route" severity failure;
        expected := flit(next_index, observed.request, packet_id);
        assert observed.payload = expected
          report "Wrong data or last for packet " & integer'image(packet_id) &
                 " flit " & integer'image(next_index) severity failure;
        if expected.last = '1' then
          if packet_id >= first_route_id then
            routes(route_bin(observed)) := true;
          end if;
          next_index := 0;
        else
          next_index := next_index + 1;
        end if;
      end if;
      exit when completed = packets'high;
    end loop;
    assert next_index = 0 report "Incomplete typed packet" severity failure;
    for index in routes'range loop
      assert routes(index) report "Missing typed route " & integer'image(index) severity failure;
    end loop;
    packet_checked <= completed;
    wait;
  end process;
end rtl;
