// ysll_yx (match 0x9400402b, mask 0xfc00707f)
// ysll.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_ULOOP
({
  vd = vs2 << (rs1 & (sew - 1));
})
