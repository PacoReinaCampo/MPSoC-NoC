// yssra_yy (match 0xac00002b, mask 0xfc00707f)
// yssra.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_LOOP
({
  VRM xrm = P.VU.get_vround_mode();
  int sh = vs1 & (sew - 1);
  int128_t val = vs2;

  INT_ROUNDING(val, xrm, sh);
  vd = val >> sh;
})
