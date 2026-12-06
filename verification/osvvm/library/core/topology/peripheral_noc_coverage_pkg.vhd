library osvvm;
use osvvm.CoveragePkg.all;

package peripheral_noc_coverage_pkg is
  procedure mark_bin(variable bins : inout CovBinType; sample : integer);
  function all_bins_covered(bins : CovBinType) return boolean;
end package peripheral_noc_coverage_pkg;

package body peripheral_noc_coverage_pkg is
  procedure mark_bin(variable bins : inout CovBinType; sample : integer) is
  begin
    for index in bins'range loop
      if sample >= bins(index).BinVal(1).min and sample <= bins(index).BinVal(1).max then
        bins(index).Count := bins(index).Count + 1;
        return;
      end if;
    end loop;
    assert false report "No NoC coverage bin for sample " & integer'image(sample) severity failure;
  end procedure;

  function all_bins_covered(bins : CovBinType) return boolean is
  begin
    for index in bins'range loop
      if bins(index).Count = 0 or bins(index).Count < bins(index).AtLeast then
        return false;
      end if;
    end loop;
    return true;
  end function;
end package body peripheral_noc_coverage_pkg;
