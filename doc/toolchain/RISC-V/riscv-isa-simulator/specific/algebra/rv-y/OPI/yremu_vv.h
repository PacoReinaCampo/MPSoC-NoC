// yremu_yy (match 0x8800202b, mask 0xfc00707f)
// yremu.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_ULOOP
({
  if (vs1 == 0)
    vd = vs2;
  else
    vd = vs2 % vs1;
})
