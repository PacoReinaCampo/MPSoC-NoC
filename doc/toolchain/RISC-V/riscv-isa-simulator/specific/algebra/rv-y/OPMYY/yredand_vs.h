// yredand_ys (match 0x0400202b, mask 0xfc00707f)
// yredand.ys: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_LOOP_REDUCTION
({
  vd_0_res &= vs2;
})
