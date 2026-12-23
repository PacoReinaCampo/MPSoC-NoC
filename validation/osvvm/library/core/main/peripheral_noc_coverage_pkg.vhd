library osvvm;
  use osvvm.CoveragePkg.all;

-- Provide shared operations on OSVVM coverage bins.
package peripheral_noc_coverage_pkg is

  -- Increment the coverage counter for the interval containing the sample.

  procedure mark_bin (
    -- Track the number of hits in each coverage interval.
    variable bins : inout CovBinType;
    -- Value to locate in the coverage intervals.
    constant SAMPLE : integer
  );
  -- Require every coverage bin to reach its minimum hit count.

  function all_bins_covered (
    -- Inspect the coverage counters and their minimum hit counts.
    constant BINS : CovBinType
  ) return boolean;

end package peripheral_noc_coverage_pkg;

-- Implement the coverage counter operations.

package body peripheral_noc_coverage_pkg is

  -- Increment the coverage counter for the interval containing the sample.

  procedure mark_bin (
    -- Track the number of hits in each coverage interval.
    variable bins : inout CovBinType;
    -- Value to locate in the coverage intervals.
    constant SAMPLE : integer
  ) is
  begin

    for index in bins'range loop

      if SAMPLE >= bins(index).BinVal(1).min and SAMPLE <= bins(index).BinVal(1).max then
        bins(index).Count := bins(index).Count + 1;
        return;
      end if;

    end loop;

    -- Require a matching bin for every sample.
    a_no_noc_coverage_bin_for_sample : assert false
      report "No NoC coverage bin for sample " & integer'image(SAMPLE) severity failure;

  end procedure mark_bin;

  -- Require every coverage bin to reach its minimum hit count.

  function all_bins_covered (
    -- Inspect the coverage counters and their minimum hit counts.
    constant BINS : CovBinType
  ) return boolean is
  begin

    for index in BINS'range loop

      if BINS(index).Count = 0 or BINS(index).Count < BINS(index).AtLeast then
        return false;
      end if;

    end loop;

    return true;

  end function all_bins_covered;

end package body peripheral_noc_coverage_pkg;
