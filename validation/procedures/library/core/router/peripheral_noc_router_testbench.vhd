use std.env.all;

-- Run the router unit vector suite.

entity peripheral_noc_traffic_tb is
end entity peripheral_noc_traffic_tb;

-- Coordinate stimulus, response checks and simulation completion.

architecture rtl of peripheral_noc_traffic_tb is

  -- Monitor the declared vector count, checked rows and completion flag.
  signal planned : natural;
  signal checked : natural;
  signal done    : boolean;

begin

  -- Run the vector file with the unit count for this suite.
  u_runner : entity work.peripheral_noc_vector_runner
    generic map (UNIT_COUNT => 5)
    port map (
      planned => planned,
      checked => checked,
      done    => done
    );

  -- Wait for the runner to finish and check its vector count.
  p_monitor : process
  begin

    wait until done;
    -- Account for every declared test vector.
    a_incomplete_noc_vector_suite : assert checked = planned
      report "Incomplete NoC vector suite" severity failure;
    report "NoC suite PASS" severity note;
    finish;
    wait;

  end process p_monitor;

end architecture rtl;
