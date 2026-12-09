// wsrl_wx (match 0xa000400b, mask 0xfc00707f)
// wsrl.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_ULOOP
({
  vd = vs2 >> (rs1 & (sew - 1));
})
