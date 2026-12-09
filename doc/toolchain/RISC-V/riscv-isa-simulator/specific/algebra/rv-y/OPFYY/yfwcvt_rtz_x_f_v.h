// yfwcvt_rtz_x_f_y (match 0x4807902b, mask 0xfc0ff07f)
// yfwcvt.rtz.x.f.y: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_NON_ALTFMT_INSN

VI_VFP_WCVT_FP_TO_INT(
  { vd = f16_to_i32(vs2, softfloat_round_minMag, true); }, // BODY16
  { vd = f32_to_i64(vs2, softfloat_round_minMag, true); }, // BODY32
  { require_extension(EXT_ZVFH); },                        // CHECK16
  { require(p->get_isa().get_zvf()); },                    // CHECK32
  int                                                      // sign
)
