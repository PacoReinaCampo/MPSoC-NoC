// yfncvtbf16_sat_f_f_wide (match 0x480f902b, mask 0xfc0ff07f)
// yfncvtbf16.sat.f.f.wide: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfncvtbf16.f.f.w vd, vs2, vm
VI_VFP_NCVT_SAT_BF16_TO_OFP8(
    {
      vd = P.VU.altfmt ? bf16_to_e5m2(bf16(vs2), true) : bf16_to_e4m3(bf16(vs2), true);
    },                                                          // BODY16
    { require_extension(EXT_ZVFOFP8MIN); }                      // CHECK16
  )

