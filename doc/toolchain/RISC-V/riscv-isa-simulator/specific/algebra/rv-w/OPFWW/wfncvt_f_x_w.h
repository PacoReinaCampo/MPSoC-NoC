// wfncvt_f_x_wide (match 0x4809900b, mask 0xfc0ff07f)
// wfncvt.f.x.wide: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_NON_ALTFMT_INSN

VI_VFP_NCVT_INT_TO_FP(
  { vd = i32_to_f16(vs2); },             // BODY32
  { vd = i64_to_f32(vs2); },             // BODY64
  { require_extension(EXT_ZVFH); },      // CHECK32
  { require(p->get_isa().get_zvf()); },  // CHECK64
  int                                    // sign
)
