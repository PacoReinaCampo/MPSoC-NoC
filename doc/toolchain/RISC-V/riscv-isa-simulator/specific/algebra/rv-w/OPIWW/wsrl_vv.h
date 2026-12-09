// wsrl_ww (match 0xa000000b, mask 0xfc00707f)
// wsrl.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_ULOOP
({
  vd = vs2 >> (vs1 & (sew - 1));
})
