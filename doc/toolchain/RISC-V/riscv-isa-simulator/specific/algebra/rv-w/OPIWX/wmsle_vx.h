// wmsle_wx (match 0x7400400b, mask 0xfc00707f)
// wmsle.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_LOOP_CMP
({
  res = vs2 <= rs1;
})
