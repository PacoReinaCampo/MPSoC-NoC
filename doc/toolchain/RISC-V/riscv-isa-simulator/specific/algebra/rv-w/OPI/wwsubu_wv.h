// wwsubu_wide_ww (match 0xd800200b, mask 0xfc00707f)
// wwsubu.wide.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_CHECK_DDS(true);
VI_VV_LOOP_WIDEN
({
  VI_WIDE_WVX_OP(vs1, -, uint);
})
