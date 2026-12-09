// ysub_yy (match 0x0800002b, mask 0xfc00707f)
// ysub.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_LOOP
({
  vd = vs2 - vs1;
})
