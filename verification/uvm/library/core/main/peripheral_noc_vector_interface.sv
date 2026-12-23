`timescale 1ns / 1ps

// Share vector formats and file access routines across the test environment.
package peripheral_noc_vector_data_pkg;
  // Group vector metadata with the expected response and mask.
  typedef struct packed {
    // Vector position and selected hardware unit.
    int index;
    int unit_id;
    bit reset;
    logic [95:0] stimulus;
    logic [95:0] expected;
    logic [95:0] mask;
  } noc_vector_t;

  // Group vector metadata with the sampled response.
  typedef struct packed {
    // Vector position and selected hardware unit.
    int index;
    int unit_id;
    bit reset;
    logic [95:0] stimulus;
    logic [95:0] response;
  } noc_vector_sample_t;

  // Read the vector path and validate the declared row count.
  task automatic open_vectors(output int vector_file,  // Opened vector file handle.
                              output int count);  // Declared vector count.
    // File handles and parsing state for the vector source.
    int    config_file;
    int    fields;
    string vector_path;

    config_file = $fopen("system.vectors", "r");
    if (config_file == 0) $fatal(1, "Cannot open system.vectors");
    fields = $fscanf(config_file, "%s", vector_path);
    $fclose(config_file);
    if (fields != 1) $fatal(1, "Missing vector file path");

    vector_file = $fopen(vector_path, "r");
    if (vector_file == 0) $fatal(1, "Cannot open %s", vector_path);
    fields = $fscanf(vector_file, "%d", count);
    if (fields != 1 || count <= 0) $fatal(1, "Invalid vector count in %s", vector_path);
  endtask

  // Reject malformed fields, invalid unit numbers and unknown comparison bits.
  task automatic read_vector(input int file_id,  // Open vector file.
                             input int index,  // Position in the sequence.
                             input int num_units,  // Number of selectable units.
                             output noc_vector_t row);  // Decoded vector fields.
    // Parsed field count and raw vector components.
    int          fields;
    int          unit_id;
    int          reset;
    logic [95:0] stimulus;
    logic [95:0] expected;
    logic [95:0] mask;

    fields = $fscanf(file_id, "%d %d %h %h %h", unit_id, reset, stimulus, expected, mask);
    if (fields != 5 || unit_id < 0 || unit_id >= num_units || reset < 0 || reset > 1)
      $fatal(1, "Invalid vector %0d", index);
    if ($isunknown(mask) || $isunknown(expected & mask) || (mask == '0 && reset == 0))
      $fatal(1, "Invalid comparison mask or expected value in vector %0d", index);
    row = {index, unit_id, reset[0], stimulus, expected, mask};
  endtask

  // Check for trailing data before closing the stimulus file.
  task automatic close_vectors(input int file_id,  // Open vector file.
                               input int count);  // Expected vector count.
    // Next character after the expected rows.
    int trailing;

    trailing = $fgetc(file_id);
    while (trailing == 9 || trailing == 10 || trailing == 13 || trailing == 32) trailing = $fgetc(file_id);
    if (trailing != -1) $fatal(1, "Extra vectors after %0d rows", count);
    $fclose(file_id);
  endtask
endpackage

// Drive and sample the shared vector bus.
interface peripheral_noc_vector_interface;
  import peripheral_noc_vector_data_pkg::*;

  // Simulation clock for the transfer interface.
  bit          clk;
  bit          rst = 1;
  bit          sample;
  int          index;
  logic [ 2:0] unit_id = 0;
  logic [95:0] stimulus = 0;
  // Signals returned by the design under test.
  wire  [95:0] response;

  // Apply a vector and allow the combinational response to settle.
  task automatic present(input noc_vector_t row  /* Stimulus vector. */);
    index    = row.index;
    unit_id  = row.unit_id[2:0];
    rst      = row.reset;
    stimulus = row.stimulus;
    #5;
  endtask

  // Capture the current interface values for the monitor.
  function automatic noc_vector_sample_t snapshot();
    return {index, 29'b0, unit_id, rst, stimulus, response};
  endfunction

  // Pulse the clock high for five simulation time units.
  task automatic next_cycle;
    clk = 1;
    #5;
    clk = 0;
  endtask

  // Compare masked responses and require coverage of each selected unit.
  task automatic run_vectors(input int num_units  /* Number of selectable units. */);
    // Input file and expected vector count.
    int                vector_file;
    int                count;
    noc_vector_t       row;
    bit          [7:0] compared;

    compared = '0;
    open_vectors(vector_file, count);
    for (int row_index = 1; row_index <= count; row_index++) begin
      read_vector(vector_file, row_index, num_units, row);
      present(row);
      if ((response & row.mask) !== (row.expected & row.mask))
        $fatal(
          1,
          "Vector %0d unit %0d saw %h, expected %h, mask %h",
          row.index,
          row.unit_id,
          response,
          row.expected,
          row.mask
        );
      if (row.mask != '0) compared[row.unit_id] = 1;
      next_cycle();
    end
    close_vectors(vector_file, count);
    for (int unit_index = 0; unit_index < num_units; unit_index++)
      if (!compared[unit_index]) $fatal(1, "No comparison for unit %0d", unit_index);
    $display("NoC vectors PASS (%0d)", count);
  endtask
endinterface
