// Share router test components across the test environment.
package peripheral_noc_classes_router_pkg;
  import peripheral_noc_classes_vector_pkg::*;

  // Coordinate the stimulus and completion checks.
  class peripheral_noc_router_test extends peripheral_vector_test;
    // Initialize the test with its test resources.
    function new(input virtual peripheral_noc_vector_interface vif  /* Shared test interface. */);
      super.new(vif, 5);
    endfunction
  endclass
endpackage
