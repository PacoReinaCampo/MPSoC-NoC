// yfcvt_rtz_x_f_y (match 0x4803902b, mask 0xfc0ff07f)
// yfcvt.rtz.x.f.y: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfcvt.rtz.x.f.v vd, vd2, vm
VI_VFP_CVT_FP_TO_INT(
  { vd = float_to_int<int16_t>(vs2, softfloat_round_minMag, true); }, // BODY16
  { vd = f32_to_i32(vs2, softfloat_round_minMag, true); }, // BODY32
  { vd = f64_to_i64(vs2, softfloat_round_minMag, true); }, // BODY64
  int                                                      // sign
)
