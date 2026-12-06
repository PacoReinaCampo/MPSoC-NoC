package peripheral_noc_classes_router_pkg;
  import peripheral_noc_classes_vector_pkg::*;

  class peripheral_noc_router_test extends peripheral_vector_test;
    function new(virtual peripheral_noc_vector_interface vif);
      super.new(vif, 5);
    endfunction
  endclass
endpackage
