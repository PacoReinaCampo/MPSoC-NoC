// yssubu_yx (match 0x8800402b, mask 0xfc00707f)
// yssubu.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_CHECK_SSS(false);
VI_LOOP_BASE
bool sat = false;

switch (sew) {
case e8: {
  VX_U_PARAMS(e8);
  vd = sat_subu<uint8_t>(vs2, rs1, sat);
  break;
}
case e16: {
  VX_U_PARAMS(e16);
  vd = sat_subu<uint16_t>(vs2, rs1, sat);
  break;
}
case e32: {
  VX_U_PARAMS(e32);
  vd = sat_subu<uint32_t>(vs2, rs1, sat);
  break;
}
default: {
  VX_U_PARAMS(e64);
  vd = sat_subu<uint64_t>(vs2, rs1, sat);
  break;
}
}
P_SET_OV(sat);
VI_LOOP_END
