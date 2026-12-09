// wfwcvt_rtz_xu_f_w (match 0x4807100b, mask 0xfc0ff07f)
// wfwcvt.rtz.xu.f.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_NON_ALTFMT_INSN

VI_VFP_WCVT_FP_TO_INT(
  { vd = f16_to_ui32(vs2, softfloat_round_minMag, true); }, // BODY16
  { vd = f32_to_ui64(vs2, softfloat_round_minMag, true); }, // BODY32
  { require_extension(EXT_ZVFH); },                         // CHECK16
  { require(p->get_isa().get_zvf()); },                     // CHECK32
  uint                                                      // sign
)
