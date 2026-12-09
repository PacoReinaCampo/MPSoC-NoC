// wnsrl_wide_wi (match 0xb000300b, mask 0xfc00707f)
// wnsrl.wide.wi: wm, ws2, zimm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_LOOP_NSHIFT
({
  vd = vs2_u >> (zimm5 & (sew * 2 - 1));
})
