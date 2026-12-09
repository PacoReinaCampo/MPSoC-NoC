// wfwcvt_f_f_w (match 0x4806100b, mask 0xfc0ff07f)
// wfwcvt.f.f.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfwcvt.f.f.v vd, vs2, vm
VI_VFP_WCVT_FP_TO_FP(
  { vd = any_f16_to_f32(vs2, P.VU.altfmt); },                      // BODY16
  { vd = f32_to_f64(vs2); },                                       // BODY32
  { require_zvfbfa_or_zvfhmin },                                   // CHECK16
  { require(p->get_isa().get_zvd()); }                             // CHECK32
)
