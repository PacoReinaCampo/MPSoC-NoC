// yxor_yy (match 0x2c00002b, mask 0xfc00707f)
// yxor.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_LOOP
({
  vd = vs1 ^ vs2;
})
