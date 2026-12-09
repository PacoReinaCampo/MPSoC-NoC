// ywsubu_wide_yy (match 0xd800202b, mask 0xfc00707f)
// ywsubu.wide.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_CHECK_DDS(true);
VI_VV_LOOP_WIDEN
({
  VI_WIDE_WVX_OP(vs1, -, uint);
})
