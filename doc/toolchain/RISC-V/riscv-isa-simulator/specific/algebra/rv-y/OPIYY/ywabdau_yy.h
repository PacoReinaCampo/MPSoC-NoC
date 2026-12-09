// ywabdau_yy (match 0xf800002b, mask 0xfc00707f)
// ywabdau.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vwabdau.vv vd, vs2, vs1, vm

require_zvabd;
require(P.VU.vsew <= e16);
VI_CHECK_DSS(true);

VI_VV_LOOP_WIDEN
({
  VI_WIDE_OP_MACRO_AND_ASSIGN(vs2, vs1, vd_w, DO_ABDU, uint);
})
