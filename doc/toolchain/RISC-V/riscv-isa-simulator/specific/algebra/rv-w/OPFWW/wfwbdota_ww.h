// wfwbdota_ww (match 0x0000b000101f, mask 0xfffffc00707f)
// wfwbdota.ww: wm, ws2x8, ci, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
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
