use std.env.all;

entity peripheral_noc_traffic_testbench is
end peripheral_noc_traffic_testbench;

architecture rtl of peripheral_noc_traffic_testbench is
  signal planned, checked : natural;
  signal done : boolean;
begin
  runner : entity work.peripheral_noc_vector_runner
    generic map (unit_count => 6)
    port map (planned, checked, done);

  monitor : process
  begin
    wait until done;
    assert checked = planned report "Incomplete NoC vector suite" severity failure;
    report "NoC suite PASS" severity note;
    finish;
    wait;
  end process;
end rtl;
