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
  use work.peripheral_noc_model_pkg.all;

-- Define the traffic model interface.
package peripheral_types_model_pkg is

  -- Match the interface of the noc traffic entity.
  component peripheral_noc_traffic is
    generic (
      -- Enable inline data checking when a separate scoreboard is unnecessary.
      CHECK_PAYLOAD : boolean := true
    );
    port (
      -- The final packet index releases the simulation completion check.
      packet_checked : out   natural range 0 to PACKETS'high := 0;
      flit_observed  : out   flit_sample_t
    );
  end component peripheral_noc_traffic;

end package peripheral_types_model_pkg;
