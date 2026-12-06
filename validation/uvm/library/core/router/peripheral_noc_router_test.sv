`include "uvm_macros.svh"

package peripheral_noc_uvm_router_pkg;
  import uvm_pkg::*;
  import peripheral_noc_uvm_vector_pkg::*;

  class peripheral_noc_router_test extends peripheral_vector_test;
    `uvm_component_utils(peripheral_noc_router_test)

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function int unit_count();
      return 5;
    endfunction
  endclass
endpackage
