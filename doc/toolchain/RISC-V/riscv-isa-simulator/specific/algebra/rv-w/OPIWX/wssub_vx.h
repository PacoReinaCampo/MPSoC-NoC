// wssub_wx (match 0x8c00400b, mask 0xfc00707f)
// wssub.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_CHECK_SSS(false);
VI_LOOP_BASE
bool sat = false;

switch (sew) {
case e8: {
  VX_PARAMS(e8);
  vd = sat_sub<int8_t, uint8_t>(vs2, rs1, sat);
  break;
}
case e16: {
  VX_PARAMS(e16);
  vd = sat_sub<int16_t, uint16_t>(vs2, rs1, sat);
  break;
}
case e32: {
  VX_PARAMS(e32);
  vd = sat_sub<int32_t, uint32_t>(vs2, rs1, sat);
  break;
}
default: {
  VX_PARAMS(e64);
  vd = sat_sub<int64_t, uint64_t>(vs2, rs1, sat);
  break;
}
}
P_SET_OV(sat);
VI_LOOP_END
