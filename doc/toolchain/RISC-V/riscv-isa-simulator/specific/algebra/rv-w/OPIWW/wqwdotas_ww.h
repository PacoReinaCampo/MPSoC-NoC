// wqwdotas_ww (match 0x00009c00001f, mask 0xfffffc00707f)
// wqwdotas.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
ZVLDOT_INIT(4);

switch (P.VU.vsew) {
  case 8: {
    require_extension(EXT_ZVQWDOTA8I);
    if (P.VU.altfmt) {
      ZVLDOT_SIMPLE_LOOP(int8_t, int8_t, uint32_t);
    } else {
      ZVLDOT_SIMPLE_LOOP(uint8_t, int8_t, uint32_t);
    }
    break;
  }
  case 16: {
    require_extension(EXT_ZVQWDOTA16I);
    if (P.VU.altfmt) {
      ZVLDOT_SIMPLE_LOOP(int16_t, int16_t, uint64_t);
    } else {
      ZVLDOT_SIMPLE_LOOP(uint16_t, int16_t, uint64_t);
    }
    break;
  }
  default: require(false);
}

VECTOR_END;
