// ysrl_yy (match 0xa000002b, mask 0xfc00707f)
// ysrl.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_ULOOP
({
  vd = vs2 >> (vs1 & (sew - 1));
})
