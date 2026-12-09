// wfwcvtbf16_f_f_w (match 0x4806900b, mask 0xfc0ff07f)
// wfwcvtbf16.f.f.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfwcvtbf16.f.f.v vd, vs2, vm
VI_VFP_WCVT_OFP8_BF16_FP(
  { vd = f16(P.VU.altfmt ? e5m2_to_bf16(vs2) : e4m3_to_bf16(vs2)); }, // BODY8
  { vd = bf16_to_f32(bf16(vs2)); },                                   // BODY16
  { require(p->extension_enabled(EXT_ZVFOFP8MIN)); },                // CHECK8
  { require_extension(EXT_ZVFBFMIN); }                               // CHECK16
)
