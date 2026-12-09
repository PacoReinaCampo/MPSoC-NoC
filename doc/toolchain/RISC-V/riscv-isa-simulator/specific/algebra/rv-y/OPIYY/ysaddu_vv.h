// ysaddu_yy (match 0x8000002b, mask 0xfc00707f)
// ysaddu.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_ULOOP
({
  bool sat = false;
  vd = vs2 + vs1;

  sat = vd < vs2;
  vd |= -(vd < vs2);

  P_SET_OV(sat);
})
