`include "uvm_macros.svh"

// Share router test components across the test environment.
package peripheral_noc_uvm_router_pkg;
  import uvm_pkg::*;
  import peripheral_noc_uvm_vector_pkg::*;

  // Coordinate the stimulus and completion checks.
  class peripheral_noc_router_test extends peripheral_vector_test;
    `uvm_component_utils(peripheral_noc_router_test)

    // Initialize the UVM object identity.
    function new(input string name,  // UVM instance name.
                 input uvm_component parent);  // Enclosing UVM component.
      super.new(name, parent);
    endfunction

    // Return the number of units exercised by this suite.
    function int unit_count();
      return 5;
    endfunction
  endclass
endpackage
