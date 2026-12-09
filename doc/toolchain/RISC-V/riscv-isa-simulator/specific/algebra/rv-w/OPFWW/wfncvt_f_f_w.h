// wfncvt_f_f_wide (match 0x480a100b, mask 0xfc0ff07f)
// wfncvt.f.f.wide: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfncvt.f.f.w vd, vs2, vm
VI_VFP_NCVT_FP_TO_FP(
  { vd = P.VU.altfmt ? f16(f32_to_bf16(vs2)) : f32_to_f16(vs2); }, // BODY32
  { vd = f64_to_f32(vs2); },                                       // BODY64
  { require_zvfbfa_or_zvfhmin },                                   // CHECK32
  { require(p->get_isa().get_zvd()); }                             // CHECK64
)
