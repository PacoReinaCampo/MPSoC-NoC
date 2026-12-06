library ieee;
use ieee.std_logic_1164.all;

use std.textio.all;

package peripheral_noc_vector_pkg is
  subtype vector_bits_t is std_logic_vector(95 downto 0);

  type vector_t is record
    unit_id  : natural range 0 to 7;
    reset    : natural range 0 to 1;
    stimulus : vector_bits_t;
    expected : vector_bits_t;
    mask     : vector_bits_t;
  end record;

  procedure read_vector(variable row : inout line; value : out vector_t);
end package peripheral_noc_vector_pkg;

package body peripheral_noc_vector_pkg is
  procedure read_vector(variable row : inout line; value : out vector_t) is
  begin
    read(row, value.unit_id);
    read(row, value.reset);
    hread(row, value.stimulus);
    hread(row, value.expected);
    hread(row, value.mask);
  end procedure;
end package body peripheral_noc_vector_pkg;
