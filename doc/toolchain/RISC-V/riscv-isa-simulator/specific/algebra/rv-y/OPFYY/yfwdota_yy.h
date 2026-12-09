// yfwdota_yy (match 0x00009000105f, mask 0xfffffc00707f)
// yfwdota.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_BASE;
ZVLDOT_INIT(2);

switch (P.VU.vsew) {
  case 16: {
    if (P.VU.altfmt) {
      require_extension(EXT_ZVFWDOTA16BF);
      ZVLDOT_LOOP(uint16_t, uint16_t, float32_t, zvfwbdot16bf_dot_acc);
    } else {
      require(false);
    }
    break;
  }
  default: require(false);
}

VECTOR_END;
