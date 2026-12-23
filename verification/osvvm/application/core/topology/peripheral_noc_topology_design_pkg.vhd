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

-- Declare the topology component for the test harness.
package peripheral_template_design_pkg is

  -- Match the interface of the noc design entity.
  component peripheral_noc_design is
    port (
      -- Clock and reset for the selected fabric and its flattened lane interface.
      clk       : in    std_logic;
      rst       : in    std_logic;
      network   : in    std_logic_vector(1 downto 0);
      in_flit   : in    std_logic_vector(1023 downto 0);
      in_last   : in    std_logic_vector(31 downto 0);
      in_valid  : in    std_logic_vector(31 downto 0);
      in_ready  : out   std_logic_vector(31 downto 0);
      out_flit  : out   std_logic_vector(1023 downto 0);
      out_last  : out   std_logic_vector(31 downto 0);
      out_valid : out   std_logic_vector(31 downto 0);
      out_ready : in    std_logic_vector(31 downto 0)
    );
  end component peripheral_noc_design;

end package peripheral_template_design_pkg;
