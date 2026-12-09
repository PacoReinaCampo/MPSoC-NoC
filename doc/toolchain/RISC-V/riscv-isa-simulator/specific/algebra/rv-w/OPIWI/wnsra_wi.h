// wnsra_wide_wi (match 0xb400300b, mask 0xfc00707f)
// wnsra.wide.wi: wm, ws2, zimm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_LOOP_NSHIFT
({
  vd = vs2 >> (zimm5 & (sew * 2 - 1));
})
