library ieee;
  use ieee.std_logic_1164.all;

-- Expose the router units through a shared 96-bit vector interface.

entity peripheral_noc_suite_design is
  port (
    -- Clock, reset and the selected unit's stimulus and response.
    clk      : in    std_logic;
    rst      : in    std_logic;
    unit_id  : in    std_logic_vector(2 downto 0);
    stimulus : in    std_logic_vector(95 downto 0);
    response : out   std_logic_vector(95 downto 0)
  );
end entity peripheral_noc_suite_design;

-- Connect the test harness to the corresponding NoC implementation.

architecture rtl of peripheral_noc_suite_design is

  -- Match the interface of the noc vector design entity.
  component peripheral_noc_vector_design is
    port (
      -- Clock, reset and the selected unit's stimulus and response.
      clk      : in    std_logic;
      rst      : in    std_logic;
      unit_id  : in    std_logic_vector(2 downto 0);
      stimulus : in    std_logic_vector(95 downto 0);
      response : out   std_logic_vector(95 downto 0)
    );
  end component peripheral_noc_vector_design;

begin

  -- Bind the selected unit to the packed test vectors.
  u_dut : peripheral_noc_vector_design
    port map (
      clk      => clk,
      rst      => rst,
      unit_id  => unit_id,
      stimulus => stimulus,
      response => response
    );

end architecture rtl;
