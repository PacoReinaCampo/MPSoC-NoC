// yslide1up_yx (match 0x3800602b, mask 0xfc00707f)
// yslide1up.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_CHECK_SLIDE(true);

VI_LOOP_BASE
if (i != 0) {
  if (sew == e8) {
    VI_XI_SLIDEUP_PARAMS(e8, 1);
    vd = vs2;
  } else if (sew == e16) {
    VI_XI_SLIDEUP_PARAMS(e16, 1);
    vd = vs2;
  } else if (sew == e32) {
    VI_XI_SLIDEUP_PARAMS(e32, 1);
    vd = vs2;
  } else if (sew == e64) {
    VI_XI_SLIDEUP_PARAMS(e64, 1);
    vd = vs2;
  }
} else {
  if (sew == e8) {
    P.VU.elt<uint8_t>(rd_num, 0, true) = RS1;
  } else if (sew == e16) {
    P.VU.elt<uint16_t>(rd_num, 0, true) = RS1;
  } else if (sew == e32) {
    P.VU.elt<uint32_t>(rd_num, 0, true) = RS1;
  } else if (sew == e64) {
    P.VU.elt<uint64_t>(rd_num, 0, true) = RS1;
  }
}
VI_LOOP_END
