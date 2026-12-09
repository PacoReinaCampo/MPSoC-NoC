// wnsrl_wide_wx (match 0xb000400b, mask 0xfc00707f)
// wnsrl.wide.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_LOOP_NSHIFT
({
  vd = vs2_u >> (rs1 & (sew * 2 - 1));
})
