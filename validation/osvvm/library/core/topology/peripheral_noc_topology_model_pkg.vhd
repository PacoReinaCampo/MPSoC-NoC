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
package peripheral_osvvm_model_pkg is

  -- Track completed packets from reset through the last test case.

  subtype packet_index_t is natural range 0 to PACKETS'high;

end package peripheral_osvvm_model_pkg;
