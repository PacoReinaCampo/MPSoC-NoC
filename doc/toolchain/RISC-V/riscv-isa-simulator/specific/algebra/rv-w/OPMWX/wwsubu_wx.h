// wwsubu_wide_wx (match 0xd800600b, mask 0xfc00707f)
// wwsubu.wide.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_CHECK_DDS(false);
VI_VX_LOOP_WIDEN
({
  VI_WIDE_WVX_OP(rs1, -, uint);
})
