// wfcvt_f_x_w (match 0x4801900b, mask 0xfc0ff07f)
// wfcvt.f.x.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VFP_CVT_INT_TO_FP(
  { vd = i32_to_f16(vs2); }, // BODY16
  { vd = i32_to_f32(vs2); }, // BODY32
  { vd = i64_to_f64(vs2); }, // BODY64
  int                        // sign
)
