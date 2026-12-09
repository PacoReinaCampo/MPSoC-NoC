// wfcvt_x_f_w (match 0x4800900b, mask 0xfc0ff07f)
// wfcvt.x.f.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfcvt.x.f.v vd, vd2, vm
VI_VFP_CVT_FP_TO_INT(
  { vd = float_to_int<int16_t>(vs2, softfloat_roundingMode, true); }, // BODY16
  { vd = f32_to_i32(vs2, softfloat_roundingMode, true); }, // BODY32
  { vd = f64_to_i64(vs2, softfloat_roundingMode, true); }, // BODY64
  int                                                      // sign
)
