// yfmv_y_f (match 0x5e00502b, mask 0xfff0707f)
// yfmv.y.f: rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VF_MERGE_LOOP({
  vd = rs1;
})
