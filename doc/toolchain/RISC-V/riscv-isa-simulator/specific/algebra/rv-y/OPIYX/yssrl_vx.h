// yssrl_yx (match 0xa800402b, mask 0xfc00707f)
// yssrl.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_ULOOP
({
  VRM xrm = P.VU.get_vround_mode();
  int sh = rs1 & (sew - 1);
  uint128_t val = vs2;

  INT_ROUNDING(val, xrm, sh);
  vd = val >> sh;
})
