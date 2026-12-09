// ymv_y_i (match 0x5e00302b, mask 0xfff0707f)
// ymv.y.i: simm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VI_MERGE_LOOP
({
  vd = simm5;
})
