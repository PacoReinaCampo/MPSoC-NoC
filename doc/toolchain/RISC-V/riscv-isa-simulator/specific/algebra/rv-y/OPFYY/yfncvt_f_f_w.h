// yfncvt_f_f_wide (match 0x480a102b, mask 0xfc0ff07f)
// yfncvt.f.f.wide: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfncvt.f.f.w vd, vs2, vm
VI_VFP_NCVT_FP_TO_FP(
  { vd = P.VU.altfmt ? f16(f32_to_bf16(vs2)) : f32_to_f16(vs2); }, // BODY32
  { vd = f64_to_f32(vs2); },                                       // BODY64
  { require_zvfbfa_or_zvfhmin },                                   // CHECK32
  { require(p->get_isa().get_zvd()); }                             // CHECK64
)
