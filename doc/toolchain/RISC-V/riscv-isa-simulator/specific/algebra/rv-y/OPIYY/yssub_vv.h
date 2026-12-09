// yssub_yy (match 0x8c00002b, mask 0xfc00707f)
// yssub.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_CHECK_SSS(true);
VI_LOOP_BASE
bool sat = false;

switch (sew) {
case e8: {
  VV_PARAMS(e8);
  vd = sat_sub<int8_t, uint8_t>(vs2, vs1, sat);
  break;
}
case e16: {
  VV_PARAMS(e16);
  vd = sat_sub<int16_t, uint16_t>(vs2, vs1, sat);
  break;
}
case e32: {
  VV_PARAMS(e32);
  vd = sat_sub<int32_t, uint32_t>(vs2, vs1, sat);
  break;
}
default: {
  VV_PARAMS(e64);
  vd = sat_sub<int64_t, uint64_t>(vs2, vs1, sat);
  break;
}
}
P_SET_OV(sat);
VI_LOOP_END
