library ieee;
  use ieee.std_logic_1164.all;
  use std.textio.all;

-- Define the vector file layout and input validation routines.
package peripheral_noc_vector_pkg is

  -- Use the same 96-bit layout for stimulus, response and comparison mask.

  subtype vector_bits_t is std_logic_vector(95 downto 0);

  -- Describe one input row and the output bits to compare.

  type vector_t is record
    -- Target unit, reset control and masked data comparison.
    unit_id  : natural range 0 to 7;
    reset    : natural range 0 to 1;
    stimulus : vector_bits_t;
    expected : vector_bits_t;
    mask     : vector_bits_t;
  end record;

  -- Select a test unit with a three-bit index.

  subtype unit_id_t is natural range 0 to 7;

  -- Record which units have been checked with a nonzero mask.

  type unit_hits_t is array (unit_id_t range <>) of boolean;

  -- Capture the selected unit and its interface before the next clock edge.

  type vector_sample_t is record
    -- Unit selection, reset state and sampled data.
    selected : unit_id_t;
    reset    : std_logic;
    stimulus : vector_bits_t;
    response : vector_bits_t;
  end record;

  -- Reject unavailable units, unknown comparison bits and empty non-reset masks.

  procedure validate_vector (
    -- Vector contents and position in the input file.
    constant VALUE      : vector_t;
    constant INDEX      : positive;
    constant UNIT_COUNT : positive
  );
  -- Decode the unit, reset, stimulus, expected result and mask from one input line.

  procedure read_vector (
    -- Consume a text line and return the decoded transaction.
    variable row : inout line;
    value        : out vector_t
  );

end package peripheral_noc_vector_pkg;

-- Implement the vector decoding and validation routines.

package body peripheral_noc_vector_pkg is

  -- Reject unavailable units, unknown comparison bits and empty non-reset masks.

  procedure validate_vector (
    -- Vector contents and position in the input file.
    constant VALUE      : vector_t;
    constant INDEX      : positive;
    constant UNIT_COUNT : positive
  ) is
  begin

    -- Reject a unit selector outside this suite.
    a_vector_unit_range : assert VALUE.unit_id < UNIT_COUNT
      report "Invalid unit in vector " & integer'image(INDEX) severity failure;
    -- Require known compared bits and a nonempty mask outside reset.
    a_invalid_comparison_mask_or_expected_value_in_vector : assert not is_x(VALUE.mask)
      and not is_x(VALUE.expected
      and VALUE.mask)
      and (VALUE.mask /= (VALUE.mask'range => '0') or VALUE.reset = 1)
      report "Invalid comparison mask or expected value in vector " & integer'image(INDEX) severity failure;

  end procedure validate_vector;

  -- Decode the unit, reset, stimulus, expected result and mask from one input line.

  procedure read_vector (
    -- Consume a text line and return the decoded transaction.
    variable row : inout line;
    value        : out vector_t
  ) is
  begin

    read(row, value.unit_id);
    read(row, value.reset);
    hread(row, value.stimulus);
    hread(row, value.expected);
    hread(row, value.mask);

  end procedure read_vector;

end package body peripheral_noc_vector_pkg;
