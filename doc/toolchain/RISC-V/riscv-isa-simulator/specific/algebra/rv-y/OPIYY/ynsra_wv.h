// ynsra_wide_yy (match 0xb400002b, mask 0xfc00707f)
// ynsra.wide.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_LOOP_NSHIFT
({
  vd = vs2 >> (vs1 & (sew * 2 - 1));
})
