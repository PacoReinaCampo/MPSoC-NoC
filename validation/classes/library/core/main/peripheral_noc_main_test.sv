package peripheral_noc_classes_vector_pkg;
  import peripheral_noc_vector_data_pkg::*;

  class peripheral_vector_driver;
    virtual peripheral_noc_vector_interface vif;

    function new(virtual peripheral_noc_vector_interface vif);
      this.vif = vif;
    endfunction

    task present(noc_vector_t request);
      vif.present(request);
    endtask

    task advance();
      vif.next_cycle();
    endtask
  endclass

  class peripheral_vector_monitor;
    virtual peripheral_noc_vector_interface vif;

    function new(virtual peripheral_noc_vector_interface vif);
      this.vif = vif;
    endfunction

    function noc_vector_sample_t observe();
      return vif.snapshot();
    endfunction
  endclass

  class peripheral_vector_scoreboard;
    int checked;
    bit [7:0] compared;

    function void compare(noc_vector_t request, noc_vector_sample_t actual);
      if (request.index != actual.index || request.unit_id != actual.unit_id ||
          request.reset != actual.reset || request.stimulus !== actual.stimulus)
        $fatal(1, "Vector inputs differ: got %0d/%0d/%b/%h, expected %0d/%0d/%b/%h",
               actual.index, actual.unit_id, actual.reset, actual.stimulus,
               request.index, request.unit_id, request.reset, request.stimulus);
      if ((actual.response & request.mask) !== (request.expected & request.mask))
        $fatal(1, "Vector %0d unit %0d saw %h, expected %h, mask %h",
               request.index, request.unit_id, actual.response, request.expected, request.mask);
      if (request.mask != '0)
        compared[request.unit_id] = 1;
      checked++;
    endfunction

    function void verify(int count, int units);
      if (checked != count)
        $fatal(1, "Expected %0d vectors, got %0d", count, checked);
      for (int unit_id = 0; unit_id < units; unit_id++)
        if (!compared[unit_id])
          $fatal(1, "No comparison for unit %0d", unit_id);
    endfunction
  endclass

  class peripheral_vector_test;
    peripheral_vector_driver driver;
    peripheral_vector_monitor monitor;
    peripheral_vector_scoreboard scoreboard;
    int units;

    function new(virtual peripheral_noc_vector_interface vif, int units);
      this.units = units;
      driver = new(vif);
      monitor = new(vif);
      scoreboard = new();
    endfunction

    task run();
      int file_id, count;
      noc_vector_t request;

      open_vectors(file_id, count);
      for (int index = 1; index <= count; index++) begin
        read_vector(file_id, index, units, request);
        driver.present(request);
        scoreboard.compare(request, monitor.observe());
        driver.advance();
      end
      close_vectors(file_id, count);
      scoreboard.verify(count, units);
      $display("NoC vectors PASS (%0d)", count);
    endtask
  endclass

  class peripheral_noc_main_test extends peripheral_vector_test;
    function new(virtual peripheral_noc_vector_interface vif);
      super.new(vif, 6);
    endfunction
  endclass
endpackage
