use std.env.all;

library osvvm;
use osvvm.CoveragePkg.all;

use work.peripheral_noc_coverage_pkg.all;

entity peripheral_noc_traffic_testbench is
end peripheral_noc_traffic_testbench;

architecture rtl of peripheral_noc_traffic_testbench is
  signal planned, checked : natural;
  signal done : boolean;
begin
  runner : entity work.peripheral_noc_vector_runner
    port map (planned, checked, done);

  monitor : process
    procedure verify_coverage(count : positive) is
      variable bins : CovBinType(1 to count) := GenBin(1, count);
    begin
      for index in 1 to count loop
        wait until checked = index;
        mark_bin(bins, checked);
      end loop;
      assert all_bins_covered(bins) report "Incomplete NoC vector coverage" severity failure;
    end procedure;
  begin
    wait until planned > 0;
    verify_coverage(planned);
    assert done report "Incomplete NoC vector run" severity failure;
    assert checked = planned report "Incomplete NoC vector suite" severity failure;
    report "NoC suite PASS" severity note;
    finish;
    wait;
  end process;
end rtl;
