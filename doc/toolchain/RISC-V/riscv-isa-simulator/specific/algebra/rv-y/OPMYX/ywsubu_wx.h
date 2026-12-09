// ywsubu_wide_yx (match 0xd800602b, mask 0xfc00707f)
// ywsubu.wide.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_CHECK_DDS(false);
VI_VX_LOOP_WIDEN
({
  VI_WIDE_WVX_OP(rs1, -, uint);
})
