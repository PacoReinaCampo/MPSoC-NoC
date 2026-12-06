library ieee;
use ieee.std_logic_1164.all;

entity peripheral_noc_suite_design is
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    unit_id  : in  std_logic_vector(2 downto 0);
    stimulus : in  std_logic_vector(95 downto 0);
    response : out std_logic_vector(95 downto 0)
    );
end peripheral_noc_suite_design;

architecture rtl of peripheral_noc_suite_design is
  component peripheral_noc_vector_design is
    port (
      clk      : in  std_logic;
      rst      : in  std_logic;
      unit_id  : in  std_logic_vector(2 downto 0);
      stimulus : in  std_logic_vector(95 downto 0);
      response : out std_logic_vector(95 downto 0)
      );
  end component;
begin
  dut : peripheral_noc_vector_design
    port map (clk, rst, unit_id, stimulus, response);
end rtl;
