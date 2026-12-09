// wssrl_wx (match 0xa800400b, mask 0xfc00707f)
// wssrl.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_ULOOP
({
  VRM xrm = P.VU.get_vround_mode();
  int sh = rs1 & (sew - 1);
  uint128_t val = vs2;

  INT_ROUNDING(val, xrm, sh);
  vd = val >> sh;
})
