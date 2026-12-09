// ynsrl_wide_yx (match 0xb000402b, mask 0xfc00707f)
// ynsrl.wide.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP_NSHIFT
({
  vd = vs2_u >> (rs1 & (sew * 2 - 1));
})
