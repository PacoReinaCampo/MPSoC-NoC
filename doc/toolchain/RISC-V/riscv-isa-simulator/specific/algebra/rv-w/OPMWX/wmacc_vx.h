// wmacc_wx (match 0xb400600b, mask 0xfc00707f)
// wmacc.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_LOOP
({
  vd = rs1 * vs2 + vd;
})
