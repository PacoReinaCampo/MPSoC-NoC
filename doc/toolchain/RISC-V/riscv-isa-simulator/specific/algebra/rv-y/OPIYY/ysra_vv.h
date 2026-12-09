// ysra_yy (match 0xa400002b, mask 0xfc00707f)
// ysra.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_LOOP
({
  vd = vs2 >> (vs1 & (sew - 1));
})
