// yfcvt_f_xu_y (match 0x4801102b, mask 0xfc0ff07f)
// yfcvt.f.xu.y: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_CVT_INT_TO_FP(
  { vd = ui32_to_f16(vs2); }, // BODY16
  { vd = ui32_to_f32(vs2); }, // BODY32
  { vd = ui64_to_f64(vs2); }, // BODY64
  uint                        // sign
)
