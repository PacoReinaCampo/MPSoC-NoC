// wfqwbdota_alt_ww (match 0x0000bc00101f, mask 0xfffffc00707f)
// wfqwbdota.alt.ww: wm, ws2x8, ci, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VFP_BASE;
ZVBDOT_INIT(4);

#define COMMA ,

switch (P.VU.vsew) {
  case 8: {
    require_extension(EXT_ZVFQWBDOTA8F);
    if (P.VU.altfmt) {
      ZVBDOT_LOOP(uint8_t, uint8_t, float32_t, zvfqbdot8f_dot_acc<ofp8_e5m2 COMMA ofp8_e5m2>);
    } else {
      ZVBDOT_LOOP(uint8_t, uint8_t, float32_t, zvfqbdot8f_dot_acc<ofp8_e4m3 COMMA ofp8_e5m2>);
    }
    break;
  }
  default: require(false);
}

VECTOR_END;
