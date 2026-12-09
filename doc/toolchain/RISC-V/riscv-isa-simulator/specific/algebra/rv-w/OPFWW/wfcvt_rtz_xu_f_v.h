// wfcvt_rtz_xu_f_w (match 0x4803100b, mask 0xfc0ff07f)
// wfcvt.rtz.xu.f.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfcvt.rtz.xu.f.v vd, vd2, vm
VI_VFP_CVT_FP_TO_INT(
  { vd = float_to_int<uint16_t>(vs2, softfloat_round_minMag, true); }, // BODY16
  { vd = f32_to_ui32(vs2, softfloat_round_minMag, true); }, // BODY32
  { vd = f64_to_ui64(vs2, softfloat_round_minMag, true); }, // BODY64
  uint                                                      // sign
)
