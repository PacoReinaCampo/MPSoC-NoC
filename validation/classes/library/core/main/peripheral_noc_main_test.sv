// Share datapath test components across the test environment.
package peripheral_noc_classes_vector_pkg;
  import peripheral_noc_vector_data_pkg::*;

  // Drive transactions on the test interface.
  class peripheral_vector_driver;
    // Interface handle for transaction-level access.
    virtual peripheral_noc_vector_interface vif;

    // Initialize the driver with its test resources.
    function new(input virtual peripheral_noc_vector_interface vif  /* Shared test interface. */);
      this.vif = vif;
    endfunction

    // Apply a vector and allow the combinational response to settle.
    task present(input noc_vector_t request  /* Requested transfer. */);
      vif.present(request);
    endtask

    // Advance the test clock to the next vector.
    task advance();
      vif.next_cycle();
    endtask
  endclass

  // Capture accepted transfers for checking.
  class peripheral_vector_monitor;
    // Interface handle for transaction-level access.
    virtual peripheral_noc_vector_interface vif;

    // Initialize the monitor with its test resources.
    function new(input virtual peripheral_noc_vector_interface vif  /* Shared test interface. */);
      this.vif = vif;
    endfunction

    // Sample the current interface response.
    function noc_vector_sample_t observe();
      return vif.snapshot();
    endfunction
  endclass

  // Check completed transactions against expected values.
  class peripheral_vector_scoreboard;
    // Completed checks and coverage state.
    int checked;
    bit [7:0] compared;

    // Check the observed response against the expected transaction.
    function void compare(input noc_vector_t request,  // Requested transfer.
                          input noc_vector_sample_t actual);  // Sampled response.
      if (request.index != actual.index || request.unit_id != actual.unit_id || request.reset != actual.reset ||
          request.stimulus !== actual.stimulus)
        $fatal(
          1,
          "Vector inputs differ: got %0d/%0d/%b/%h, expected %0d/%0d/%b/%h",
          actual.index,
          actual.unit_id,
          actual.reset,
          actual.stimulus,
          request.index,
          request.unit_id,
          request.reset,
          request.stimulus
        );
      if ((actual.response & request.mask) !== (request.expected & request.mask))
        $fatal(
          1,
          "Vector %0d unit %0d saw %h, expected %h, mask %h",
          request.index,
          request.unit_id,
          actual.response,
          request.expected,
          request.mask
        );
      if (request.mask != '0) compared[request.unit_id] = 1;
      checked++;
    endfunction

    // Check the vector count and require a comparison for each unit.
    function void verify(input int count,  // Expected vector count.
                         input int num_units);  // Number of selectable units.
      if (checked != count) $fatal(1, "Expected %0d vectors, got %0d", count, checked);
      for (int unit_id = 0; unit_id < num_units; unit_id++)
      if (!compared[unit_id]) $fatal(1, "No comparison for unit %0d", unit_id);
    endfunction
  endclass

  // Coordinate the stimulus and completion checks.
  class peripheral_vector_test;
    // Stimulus and observation components.
    peripheral_vector_driver driver;
    peripheral_vector_monitor monitor;
    peripheral_vector_scoreboard scoreboard;
    int num_units;

    // Initialize the test with its test resources.
    function new(input virtual peripheral_noc_vector_interface vif,  // Shared test interface.
                 input int num_units);  // Number of selectable units.
      this.num_units = num_units;
      driver         = new(vif);
      monitor        = new(vif);
      scoreboard     = new();
    endfunction

    // Launch the verification scenario.
    task run();
      // Vector file descriptor and row count.
      int          file_id;
      int          count;
      noc_vector_t request;

      open_vectors(file_id, count);
      for (int index = 1; index <= count; index++) begin
        read_vector(file_id, index, num_units, request);
        driver.present(request);
        scoreboard.compare(request, monitor.observe());
        driver.advance();
      end
      close_vectors(file_id, count);
      scoreboard.verify(count, num_units);
      $display("NoC vectors PASS (%0d)", count);
    endtask
  endclass

  // Coordinate the stimulus and completion checks.
  class peripheral_noc_main_test extends peripheral_vector_test;
    // Initialize the test with its test resources.
    function new(input virtual peripheral_noc_vector_interface vif);  // Shared test interface.
      super.new(vif, 6);
    endfunction
  endclass
endpackage
