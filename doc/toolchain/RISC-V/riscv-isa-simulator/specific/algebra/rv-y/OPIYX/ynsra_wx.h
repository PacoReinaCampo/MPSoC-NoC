// ynsra_wide_yx (match 0xb400402b, mask 0xfc00707f)
// ynsra.wide.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP_NSHIFT
({
  vd = vs2 >> (rs1 & (sew * 2 - 1));
})
