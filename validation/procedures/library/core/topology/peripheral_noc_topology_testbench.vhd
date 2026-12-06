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

use std.env.all;

use work.peripheral_noc_model_pkg.all;
use work.peripheral_types_model_pkg.all;

entity peripheral_noc_traffic_testbench is
end peripheral_noc_traffic_testbench;

architecture rtl of peripheral_noc_traffic_testbench is
  signal packet_checked : natural range 0 to packets'high;
begin
  model : peripheral_noc_traffic
    port map (
      packet_checked => packet_checked,
      flit_observed  => open
      );

  stimulus : process
  begin
    wait until packet_checked = packets'high;
    report "NoC core PASS" severity note;
    finish;
    wait;
  end process;
end rtl;
