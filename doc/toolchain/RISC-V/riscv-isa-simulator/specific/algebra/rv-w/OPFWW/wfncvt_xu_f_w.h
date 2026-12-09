// wfncvt_xu_f_wide (match 0x4808100b, mask 0xfc0ff07f)
// wfncvt.xu.f.wide: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfncvt.xu.f.w vd, vs2, vm
if (p->extension_enabled(EXT_ZVFBFA) && P.VU.vsew >= 16 && P.VU.altfmt)
  require(false);

VI_VFP_NCVT_FP_TO_INT(
  { vd = VFP_16_TOINT(uint8_t, vs2, softfloat_roundingMode, true); }, // BODY16
  { vd = float_to_int<uint16_t>(vs2, softfloat_roundingMode, true); }, // BODY32
  { vd = f64_to_ui32(vs2, softfloat_roundingMode, true); }, // BODY64
  { require_zvfbfa_or_zvfh; },                              // CHECK16
  { require(p->get_isa().get_zvf()); },                     // CHECK32
  { require(p->get_isa().get_zvd()); },                     // CHECK64
  uint                                                      // sign
)
