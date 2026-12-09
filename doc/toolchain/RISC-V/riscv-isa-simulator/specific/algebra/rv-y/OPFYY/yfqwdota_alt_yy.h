// yfqwdota_alt_yy (match 0x00009c00105f, mask 0xfffffc00707f)
// yfqwdota.alt.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_BASE;
ZVLDOT_INIT(4);

#define COMMA ,

switch (P.VU.vsew) {
  case 8: {
    require_extension(EXT_ZVFQWDOTA8F);
    if (P.VU.altfmt) {
      ZVLDOT_LOOP(uint8_t, uint8_t, float32_t, zvfqbdot8f_dot_acc<ofp8_e5m2 COMMA ofp8_e5m2>);
    } else {
      ZVLDOT_LOOP(uint8_t, uint8_t, float32_t, zvfqbdot8f_dot_acc<ofp8_e4m3 COMMA ofp8_e5m2>);
    }
    break;
  }
  default: require(false);
}

VECTOR_END;
