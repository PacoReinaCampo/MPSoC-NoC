// yfwbdota_yy (match 0x0000b000105f, mask 0xfffffc00707f)
// yfwbdota.yy: ym, ys2x8, ci, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_BASE;
ZVBDOT_INIT(2);

switch (P.VU.vsew) {
  case 16: {
    if (P.VU.altfmt) {
      require_extension(EXT_ZVFWBDOTA16BF);
      ZVBDOT_LOOP(uint16_t, uint16_t, float32_t, zvfwbdot16bf_dot_acc);
    } else {
      require(false);
    }
    break;
  }
  default: require(false);
}

VECTOR_END;
