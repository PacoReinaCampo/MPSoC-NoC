// wsadd_wi (match 0x8400300b, mask 0xfc00707f)
// wsadd.wi: wm, ws2, simm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_CHECK_SSS(false);
VI_LOOP_BASE
bool sat = false;
switch (sew) {
case e8: {
  VI_PARAMS(e8);
  vd = sat_add<int8_t, uint8_t>(vs2, vsext(simm5, sew), sat);
  break;
}
case e16: {
  VI_PARAMS(e16);
  vd = sat_add<int16_t, uint16_t>(vs2, vsext(simm5, sew), sat);
  break;
}
case e32: {
  VI_PARAMS(e32);
  vd = sat_add<int32_t, uint32_t>(vs2, vsext(simm5, sew), sat);
  break;
}
default: {
  VI_PARAMS(e64);
  vd = sat_add<int64_t, uint64_t>(vs2, vsext(simm5, sew), sat);
  break;
}
}
P_SET_OV(sat);
VI_LOOP_END
