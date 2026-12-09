// wssra_wx (match 0xac00400b, mask 0xfc00707f)
// wssra.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_LOOP
({
  VRM xrm = P.VU.get_vround_mode();
  int sh = rs1 & (sew - 1);
  int128_t val = vs2;

  INT_ROUNDING(val, xrm, sh);
  vd = val >> sh;
})
