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
  use work.peripheral_template_design_pkg.all;

-- Expose a common lane interface for router and mesh configurations.

entity peripheral_template_design is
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
end entity peripheral_template_design;

-- Connect the test harness to the corresponding NoC implementation.

architecture rtl of peripheral_template_design is

begin

  -- Bind the selected topology to the shared lane signals.
  u_design_dut : peripheral_noc_design
    port map (
      clk       => clk,
      rst       => rst,
      network   => network,
      in_flit   => in_flit,
      in_last   => in_last,
      in_valid  => in_valid,
      in_ready  => in_ready,
      out_flit  => out_flit,
      out_last  => out_last,
      out_valid => out_valid,
      out_ready => out_ready
    );

end architecture rtl;
