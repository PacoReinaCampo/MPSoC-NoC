// yfcvt_rtz_xu_f_y (match 0x4803102b, mask 0xfc0ff07f)
// yfcvt.rtz.xu.f.y: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfcvt.rtz.xu.f.v vd, vd2, vm
VI_VFP_CVT_FP_TO_INT(
  { vd = float_to_int<uint16_t>(vs2, softfloat_round_minMag, true); }, // BODY16
  { vd = f32_to_ui32(vs2, softfloat_round_minMag, true); }, // BODY32
  { vd = f64_to_ui64(vs2, softfloat_round_minMag, true); }, // BODY64
  uint                                                      // sign
)
