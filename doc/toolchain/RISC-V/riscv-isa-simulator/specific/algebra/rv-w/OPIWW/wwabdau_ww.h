// wwabdau_ww (match 0xf800000b, mask 0xfc00707f)
// wwabdau.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vwabdau.vv vd, vs2, vs1, vm

require_zvabd;
require(P.VU.vsew <= e16);
VI_CHECK_DSS(true);

VI_VV_LOOP_WIDEN
({
  VI_WIDE_OP_MACRO_AND_ASSIGN(vs2, vs1, vd_w, DO_ABDU, uint);
})
