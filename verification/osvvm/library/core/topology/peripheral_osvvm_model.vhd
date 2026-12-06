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
begin
  traffic : entity work.peripheral_noc_traffic
    port map (
      packet_checked => completed
      );

  coverage : process
    variable bins : CovBinType(packets'range);
  begin
    bins := GenBin(packets'low, packets'high);
    for packet_id in packets'range loop
      wait until completed = packet_id;
      mark_bin(bins, completed);
      if packet_id = packets'high then
        assert all_bins_covered(bins) report "NoC route coverage is incomplete" severity failure;
      end if;
      packet_checked <= packet_id;
    end loop;
    wait;
  end process;
end rtl;
