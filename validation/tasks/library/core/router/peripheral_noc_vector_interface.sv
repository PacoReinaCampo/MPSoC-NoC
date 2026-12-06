`timescale 1ns/1ps

package peripheral_noc_vector_data_pkg;
  typedef struct packed {
    int index;
    int unit_id;
    bit reset;
    logic [95:0] stimulus;
    logic [95:0] expected;
    logic [95:0] mask;
  } noc_vector_t;

  typedef struct packed {
    int index;
    int unit_id;
    bit reset;
    logic [95:0] stimulus;
    logic [95:0] response;
  } noc_vector_sample_t;

  task automatic open_vectors(output int vector_file, output int count);
    int config_file, fields;
    string vector_path;

    config_file = $fopen("system.vectors", "r");
    if (config_file == 0)
      $fatal(1, "Cannot open system.vectors");
    fields = $fscanf(config_file, "%s", vector_path);
    $fclose(config_file);
    if (fields != 1)
      $fatal(1, "Missing vector file path");

    vector_file = $fopen(vector_path, "r");
    if (vector_file == 0)
      $fatal(1, "Cannot open %s", vector_path);
    fields = $fscanf(vector_file, "%d", count);
    if (fields != 1 || count <= 0)
      $fatal(1, "Invalid vector count in %s", vector_path);
  endtask

  task automatic read_vector(input int file_id, input int index, input int units, output noc_vector_t row);
    int fields, unit_id, reset;
    logic [95:0] stimulus, expected, mask;

    fields = $fscanf(file_id, "%d %d %h %h %h", unit_id, reset, stimulus, expected, mask);
    if (fields != 5 || unit_id < 0 || unit_id >= units || reset < 0 || reset > 1)
      $fatal(1, "Invalid vector %0d", index);
    if ($isunknown(mask) || $isunknown(expected & mask) || (mask == '0 && reset == 0))
      $fatal(1, "Invalid comparison mask or expected value in vector %0d", index);
    row = {index, unit_id, reset[0], stimulus, expected, mask};
  endtask

  task automatic close_vectors(input int file_id, input int count);
    int trailing;

    trailing = $fgetc(file_id);
    while (trailing == 9 || trailing == 10 || trailing == 13 || trailing == 32)
      trailing = $fgetc(file_id);
    if (trailing != -1)
      $fatal(1, "Extra vectors after %0d rows", count);
    $fclose(file_id);
  endtask
endpackage

interface peripheral_noc_vector_interface;
  import peripheral_noc_vector_data_pkg::*;

  bit clk;
  bit rst = 1;
  bit sample;
  int index;
  logic [2:0] unit_id = 0;
  logic [95:0] stimulus = 0;
  wire [95:0] response;

  task automatic present(input noc_vector_t row);
    index = row.index;
    unit_id = row.unit_id[2:0];
    rst = row.reset;
    stimulus = row.stimulus;
    #5;
  endtask

  function automatic noc_vector_sample_t snapshot();
    return {index, 29'b0, unit_id, rst, stimulus, response};
  endfunction

  task automatic next_cycle;
    clk = 1;
    #5;
    clk = 0;
  endtask

  task automatic run_vectors(input int units);
    int vector_file, count;
    noc_vector_t row;
    bit [7:0] compared;

    compared = '0;
    open_vectors(vector_file, count);
    for (int row_index = 1; row_index <= count; row_index++) begin
      read_vector(vector_file, row_index, units, row);
      present(row);
      if ((response & row.mask) !== (row.expected & row.mask))
        $fatal(1, "Vector %0d unit %0d saw %h, expected %h, mask %h",
               row.index, row.unit_id, response, row.expected, row.mask);
      if (row.mask != '0)
        compared[row.unit_id] = 1;
      next_cycle();
    end
    close_vectors(vector_file, count);
    for (int unit_index = 0; unit_index < units; unit_index++)
      if (!compared[unit_index])
        $fatal(1, "No comparison for unit %0d", unit_index);
    $display("NoC vectors PASS (%0d)", count);
  endtask
endinterface
