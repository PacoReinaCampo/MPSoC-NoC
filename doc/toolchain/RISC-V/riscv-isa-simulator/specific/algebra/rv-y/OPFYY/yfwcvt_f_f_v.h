// yfwcvt_f_f_y (match 0x4806102b, mask 0xfc0ff07f)
// yfwcvt.f.f.y: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfwcvt.f.f.v vd, vs2, vm
VI_VFP_WCVT_FP_TO_FP(
  { vd = any_f16_to_f32(vs2, P.VU.altfmt); },                      // BODY16
  { vd = f32_to_f64(vs2); },                                       // BODY32
  { require_zvfbfa_or_zvfhmin },                                   // CHECK16
  { require(p->get_isa().get_zvd()); }                             // CHECK32
)
