// wwabdau_wx (match 0xf800400b, mask 0xfc00707f)
// wwabdau.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vwabdau.vx vd, vs2, rs1, vm

require_zvabd;
require(P.VU.vsew <= e16);
VI_CHECK_DSS(false);

VI_VX_LOOP_WIDEN
({
  VI_WIDE_OP_MACRO_AND_ASSIGN(vs2, rs1, vd_w, DO_ABDU, uint);
})
