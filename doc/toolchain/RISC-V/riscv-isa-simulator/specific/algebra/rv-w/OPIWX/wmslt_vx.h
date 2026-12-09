// wmslt_wx (match 0x6c00400b, mask 0xfc00707f)
// wmslt.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_LOOP_CMP
({
  res = vs2 < rs1;
})
