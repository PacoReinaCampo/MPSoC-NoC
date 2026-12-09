// wnsrl_wide_ww (match 0xb000000b, mask 0xfc00707f)
// wnsrl.wide.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP_NSHIFT
({
  vd = vs2_u >> (vs1 & (sew * 2 - 1));
})
