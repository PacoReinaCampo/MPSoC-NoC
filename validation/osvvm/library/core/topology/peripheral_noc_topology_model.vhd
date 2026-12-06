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

entity peripheral_osvvm_model is
  port (
    packet_checked : out packet_index_t := 0
    );
end peripheral_osvvm_model;

architecture rtl of peripheral_osvvm_model is
  signal completed : packet_index_t;
  signal observed : flit_sample_t;
begin
  traffic : entity work.peripheral_noc_traffic
    port map (
      packet_checked => completed,
      flit_observed  => observed
      );

  coverage : process
    variable bins : CovBinType(1 to route_count) := (others => ONE_BIN(ONE_BIN'low));
  begin
    for route_index in bins'range loop
      bins(route_index).BinVal(1) := (route_index, route_index);
    end loop;
    loop
      wait on observed, completed;
      if observed'event and observed.packet_id >= first_route_id and observed.payload.last = '1' then
        mark_bin(bins, route_bin(observed));
      end if;
      exit when completed = packets'high;
    end loop;
    assert all_bins_covered(bins) report "NoC route coverage is incomplete" severity failure;
    packet_checked <= completed;
    wait;
  end process;
end rtl;
