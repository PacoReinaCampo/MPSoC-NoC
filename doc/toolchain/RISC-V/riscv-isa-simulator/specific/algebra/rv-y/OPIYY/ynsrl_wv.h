// ynsrl_wide_yy (match 0xb000002b, mask 0xfc00707f)
// ynsrl.wide.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_LOOP_NSHIFT
({
  vd = vs2_u >> (vs1 & (sew * 2 - 1));
})
