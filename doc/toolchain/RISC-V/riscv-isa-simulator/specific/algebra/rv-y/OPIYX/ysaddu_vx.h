// ysaddu_yx (match 0x8000402b, mask 0xfc00707f)
// ysaddu.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_ULOOP
({
  bool sat = false;
  vd = vs2 + rs1;

  sat = vd < vs2;
  vd |= -(vd < vs2);

  P_SET_OV(sat);

})
