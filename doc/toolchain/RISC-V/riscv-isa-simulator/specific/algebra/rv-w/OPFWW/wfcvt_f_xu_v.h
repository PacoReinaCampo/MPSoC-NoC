// wfcvt_f_xu_w (match 0x4801100b, mask 0xfc0ff07f)
// wfcvt.f.xu.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VFP_CVT_INT_TO_FP(
  { vd = ui32_to_f16(vs2); }, // BODY16
  { vd = ui32_to_f32(vs2); }, // BODY32
  { vd = ui64_to_f64(vs2); }, // BODY64
  uint                        // sign
)
