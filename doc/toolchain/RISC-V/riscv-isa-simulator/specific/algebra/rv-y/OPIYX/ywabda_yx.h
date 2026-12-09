// ywabda_yx (match 0xf400402b, mask 0xfc00707f)
// ywabda.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vwabda.vx vd, vs2, rs1, vm

require_zvabd;
require(P.VU.vsew <= e16);
VI_CHECK_DSS(false);

VI_VX_LOOP_WIDEN
({
  VI_WIDE_OP_MACRO_AND_ASSIGN(vs2, rs1, vd_w, DO_ABD, int);
})
