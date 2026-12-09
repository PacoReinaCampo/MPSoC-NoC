// wmsleu_wx (match 0x7000400b, mask 0xfc00707f)
// wmsleu.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_ULOOP_CMP
({
  res = vs2 <= rs1;
})
