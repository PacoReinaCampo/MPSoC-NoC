// ymv_y_x (match 0x5e00402b, mask 0xfff0707f)
// ymv.y.x: rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_MERGE_LOOP
({
  vd = rs1;
})
