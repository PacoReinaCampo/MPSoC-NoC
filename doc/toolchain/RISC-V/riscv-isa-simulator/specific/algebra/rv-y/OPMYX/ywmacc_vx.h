// ywmacc_yx (match 0xf400602b, mask 0xfc00707f)
// ywmacc.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_CHECK_DSS(false);
VI_VX_LOOP_WIDEN
({
  VI_WIDE_OP_AND_ASSIGN(vs2, rs1, vd_w, *, +, int);
})
