// ynclipu_wide_yy (match 0xb800002b, mask 0xfc00707f)
// ynclipu.wide.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_LOOP_NARROW
({
  VRM xrm = P.VU.get_vround_mode();
  uint64_t uint_max = UINT64_MAX >> (64 - P.VU.vsew);
  uint64_t sign_mask = UINT64_MAX << P.VU.vsew;
  uint128_t result = vs2_u;
  unsigned shift = vs1 & ((sew * 2) - 1);

  // rounding
  INT_ROUNDING(result, xrm, shift);

  result = result >> shift;

  // saturation
  if (result & sign_mask) {
    result = uint_max;
    P_SET_OV(1);
  }

  vd = result;
})
