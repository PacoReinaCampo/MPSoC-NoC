// wdivu_wx (match 0x8000600b, mask 0xfc00707f)
// wdivu.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_ULOOP
({
  if (rs1 == 0)
    vd = -1;
  else
    vd = vs2 / rs1;
})
