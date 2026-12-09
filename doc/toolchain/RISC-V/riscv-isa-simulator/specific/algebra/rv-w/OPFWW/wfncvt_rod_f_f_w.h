// wfncvt_rod_f_f_wide (match 0x480a900b, mask 0xfc0ff07f)
// wfncvt.rod.f.f.wide: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfncvt.rod.f.f.w vd, vs2, vm
VI_VFP_NCVT_FP_TO_FP(
  {                                                              // BODY32
    softfloat_roundingMode = softfloat_round_odd;
    vd = P.VU.altfmt ? f16(f32_to_bf16(vs2)) : f32_to_f16(vs2);
  },
  {                                                              // BODY64
    softfloat_roundingMode = softfloat_round_odd;
    vd = f64_to_f32(vs2);
  },
  { require_zvfbfa_or_zvfh; },                                   // CHECK32
  { require(p->get_isa().get_zvd()); }                           // CHECK64
)
