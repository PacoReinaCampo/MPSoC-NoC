// yfwcvtbf16_f_f_y (match 0x4806902b, mask 0xfc0ff07f)
// yfwcvtbf16.f.f.y: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfwcvtbf16.f.f.v vd, vs2, vm
VI_VFP_WCVT_OFP8_BF16_FP(
  { vd = f16(P.VU.altfmt ? e5m2_to_bf16(vs2) : e4m3_to_bf16(vs2)); }, // BODY8
  { vd = bf16_to_f32(bf16(vs2)); },                                   // BODY16
  { require(p->extension_enabled(EXT_ZVFOFP8MIN)); },                // CHECK8
  { require_extension(EXT_ZVFBFMIN); }                               // CHECK16
)
