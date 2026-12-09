// ynclipu_wide_yx (match 0xb800402b, mask 0xfc00707f)
// ynclipu.wide.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP_NARROW
({
  VRM xrm = P.VU.get_vround_mode();
  uint64_t uint_max = UINT64_MAX >> (64 - P.VU.vsew);
  uint64_t sign_mask = UINT64_MAX << P.VU.vsew;
  uint128_t result = vs2_u;
  unsigned shift = rs1 & ((sew * 2) - 1);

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
