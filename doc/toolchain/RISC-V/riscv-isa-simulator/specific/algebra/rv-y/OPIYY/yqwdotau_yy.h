// yqwdotau_yy (match 0x00009800005f, mask 0xfffffc00707f)
// yqwdotau.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
ZVLDOT_INIT(4);

switch (P.VU.vsew) {
  case 8: {
    require_extension(EXT_ZVQWDOTA8I);
    if (P.VU.altfmt) {
      ZVLDOT_SIMPLE_LOOP(int8_t, uint8_t, uint32_t);
    } else {
      ZVLDOT_SIMPLE_LOOP(uint8_t, uint8_t, uint32_t);
    }
    break;
  }
  case 16: {
    require_extension(EXT_ZVQWDOTA16I);
    if (P.VU.altfmt) {
      ZVLDOT_SIMPLE_LOOP(int16_t, uint16_t, uint64_t);
    } else {
      ZVLDOT_SIMPLE_LOOP(uint16_t, uint16_t, uint64_t);
    }
    break;
  }
  default: require(false);
}

VECTOR_END;
