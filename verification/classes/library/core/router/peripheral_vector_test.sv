package peripheral_noc_vector_test_pkg;
  class peripheral_noc_vector_test;
    virtual peripheral_noc_vector_interface vif;

    function new(virtual peripheral_noc_vector_interface vif);
      this.vif = vif;
    endfunction

    task run();
      vif.run_vectors();
    endtask
  endclass
endpackage
