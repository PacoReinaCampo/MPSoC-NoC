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

  subtype unit_id_t is natural range 0 to 7;
  type unit_hits_t is array (unit_id_t range <>) of boolean;
  type vector_sample_t is record
    selected : unit_id_t;
    reset    : std_logic;
    stimulus : vector_bits_t;
    response : vector_bits_t;
  end record;

  procedure validate_vector(value : vector_t; index : positive; unit_count : positive);
  procedure read_vector(variable row : inout line; value : out vector_t);
end package peripheral_noc_vector_pkg;

package body peripheral_noc_vector_pkg is
  procedure validate_vector(value : vector_t; index : positive; unit_count : positive) is
  begin
    assert value.unit_id < unit_count
      report "Invalid unit in vector " & integer'image(index) severity failure;
    assert not is_x(value.mask) and not is_x(value.expected and value.mask)
      and (value.mask /= (value.mask'range => '0') or value.reset = 1)
      report "Invalid comparison mask or expected value in vector " & integer'image(index) severity failure;
  end procedure;

  procedure read_vector(variable row : inout line; value : out vector_t) is
  begin
    read(row, value.unit_id);
    read(row, value.reset);
    hread(row, value.stimulus);
    hread(row, value.expected);
    hread(row, value.mask);
  end procedure;
end package body peripheral_noc_vector_pkg;
