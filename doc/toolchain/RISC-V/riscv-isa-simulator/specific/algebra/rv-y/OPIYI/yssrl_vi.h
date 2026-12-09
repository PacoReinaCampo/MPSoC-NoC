// yssrl_yi (match 0xa800302b, mask 0xfc00707f)
// yssrl.yi: ym, ys2, zimm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VI_ULOOP
({
  VRM xrm = P.VU.get_vround_mode();
  int sh = zimm5 & (sew - 1);
  uint128_t val = vs2;

  INT_ROUNDING(val, xrm, sh);
  vd = val >> sh;
})
