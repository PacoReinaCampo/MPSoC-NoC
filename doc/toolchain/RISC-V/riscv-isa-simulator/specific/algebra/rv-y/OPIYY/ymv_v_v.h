// ymv_y_y (match 0x5e00002b, mask 0xfff0707f)
// ymv.y.y: ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_MERGE_LOOP
({
  vd = vs1;
})
