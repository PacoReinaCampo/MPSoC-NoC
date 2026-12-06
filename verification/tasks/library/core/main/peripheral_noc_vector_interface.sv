`timescale 1ns/1ps

interface peripheral_noc_vector_interface;
  bit clk;
  bit rst = 1;
  logic [2:0] unit_id = 0;
  logic [95:0] stimulus = 0;
  wire [95:0] response;

  task automatic run_vectors();
    int config_file, vector_file, count, reset_value, selected_unit, fields, trailing;
    logic [95:0] inputs, expected, mask;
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

    for (int index = 1; index <= count; index++) begin
      fields = $fscanf(vector_file, "%d %d %h %h %h", selected_unit, reset_value, inputs, expected, mask);
      if (fields != 5 || selected_unit < 0 || selected_unit > 7 || reset_value < 0 || reset_value > 1)
        $fatal(1, "Invalid vector %0d", index);

      unit_id = selected_unit[2:0];
      rst = reset_value[0];
      stimulus = inputs;
      #5;
      if ((response & mask) !== (expected & mask))
        $fatal(1, "Vector %0d unit %0d saw %h, expected %h, mask %h", index, selected_unit, response, expected, mask);
      clk = 1;
      #5;
      clk = 0;
    end

    trailing = $fgetc(vector_file);
    while (trailing == 9 || trailing == 10 || trailing == 13 || trailing == 32)
      trailing = $fgetc(vector_file);
    if (trailing != -1)
      $fatal(1, "Extra vectors after %0d rows", count);
    $fclose(vector_file);
    $display("NoC vectors PASS (%0d)", count);
  endtask
endinterface
