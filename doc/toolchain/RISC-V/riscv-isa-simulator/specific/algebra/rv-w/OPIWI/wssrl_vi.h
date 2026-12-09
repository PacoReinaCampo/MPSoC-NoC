// wssrl_wi (match 0xa800300b, mask 0xfc00707f)
// wssrl.wi: wm, ws2, zimm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_ULOOP
({
  VRM xrm = P.VU.get_vround_mode();
  int sh = zimm5 & (sew - 1);
  uint128_t val = vs2;

  INT_ROUNDING(val, xrm, sh);
  vd = val >> sh;
})
