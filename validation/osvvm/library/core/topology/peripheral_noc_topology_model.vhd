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

library osvvm;
  use osvvm.CoveragePkg.all;
  use work.peripheral_noc_coverage_pkg.all;
  use work.peripheral_noc_model_pkg.all;
  use work.peripheral_osvvm_model_pkg.all;

-- Track completed packets from the traffic generator.

entity peripheral_osvvm_model is
  port (
    -- The final packet index releases the simulation completion check.
    packet_checked : out   packet_index_t := 0
  );
end entity peripheral_osvvm_model;

-- Observe traffic and release the completion count after checking the route sweep.

architecture rtl of peripheral_osvvm_model is

  -- Completion index and most recently observed output flit.
  signal completed : packet_index_t;
  signal observed  : flit_sample_t;

begin

  -- Generate transfers and expose accepted output flits.
  u_traffic : entity work.peripheral_noc_traffic
    port map (
      packet_checked => completed,
      flit_observed  => observed
    );

  -- Count completed routing probes before reporting packet completion.
  p_coverage : process

    -- Track the number of hits in each coverage interval.
    variable bins : CovBinType(1 to ROUTE_COUNT) := (others => ONE_BIN(ONE_BIN'low));

  begin

    for route_index in bins'range loop

      bins(route_index).BinVal(1) := (route_index, route_index);

    end loop;

    loop

      wait on observed, completed;

      if observed'event and observed.packet_id >= FIRST_ROUTE_ID and observed.payload.last = '1' then
        mark_bin(bins, route_bin(observed));
      end if;

      exit when completed = PACKETS'high;

    end loop;

    -- Require a completed transfer in each route bin.
    a_noc_route_coverage_is_incomplete : assert all_bins_covered(bins)
      report "NoC route coverage is incomplete" severity failure;
    packet_checked <= completed;
    wait;

  end process p_coverage;

end architecture rtl;
