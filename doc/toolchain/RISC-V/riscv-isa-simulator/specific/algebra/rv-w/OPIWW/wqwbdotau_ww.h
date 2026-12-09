// wqwbdotau_ww (match 0x0000b800001f, mask 0xfffffc00707f)
// wqwbdotau.ww: wm, ws2x8, ci, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
ZVBDOT_INIT(4);

switch (P.VU.vsew) {
  case 8: {
    require_extension(EXT_ZVQWBDOTA8I);
    if (P.VU.altfmt) {
      ZVBDOT_SIMPLE_LOOP(int8_t, uint8_t, uint32_t);
    } else {
      ZVBDOT_SIMPLE_LOOP(uint8_t, uint8_t, uint32_t);
    }
    break;
  }
  case 16: {
    require_extension(EXT_ZVQWBDOTA16I);
    if (P.VU.altfmt) {
      ZVBDOT_SIMPLE_LOOP(int16_t, uint16_t, uint64_t);
    } else {
      ZVBDOT_SIMPLE_LOOP(uint16_t, uint16_t, uint64_t);
    }
    break;
  }
  default: require(false);
}

VECTOR_END;
