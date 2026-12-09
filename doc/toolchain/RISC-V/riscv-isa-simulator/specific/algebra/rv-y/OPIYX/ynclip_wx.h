// ynclip_wide_yx (match 0xbc00402b, mask 0xfc00707f)
// ynclip.wide.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP_NARROW
({
  VRM xrm = P.VU.get_vround_mode();
  int64_t int_max = INT64_MAX >> (64 - P.VU.vsew);
  int64_t int_min = INT64_MIN >> (64 - P.VU.vsew);
  int128_t result = vs2;
  unsigned shift = rs1 & ((sew * 2) - 1);

  // rounding
  INT_ROUNDING(result, xrm, shift);

  result = result >> shift;

  // saturation
  if (result < int_min) {
    result = int_min;
    P_SET_OV(1);
  } else if (result > int_max) {
    result = int_max;
    P_SET_OV(1);
  }

  vd = result;
})
