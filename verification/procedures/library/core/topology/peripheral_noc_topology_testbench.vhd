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

-- Run the topology traffic tests.

entity peripheral_noc_traffic_tb is
end entity peripheral_noc_traffic_tb;

-- Coordinate stimulus, response checks and simulation completion.

architecture rtl of peripheral_noc_traffic_tb is

  -- The final packet index releases the simulation completion check.
  signal packet_checked : natural range 0 to PACKETS'high;

begin

  -- Monitor packet delivery across the selected fabric.
  u_model : peripheral_noc_traffic
    port map (
      packet_checked => packet_checked,
      flit_observed  => open
    );

  -- Finish once the last directed packet has been checked.
  p_stimulus : process
  begin

    wait until packet_checked = PACKETS'high;
    report "NoC core PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture rtl;
