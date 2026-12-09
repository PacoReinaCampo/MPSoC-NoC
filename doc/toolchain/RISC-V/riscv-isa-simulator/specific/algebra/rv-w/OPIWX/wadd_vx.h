// wadd_wx (match 0x0000400b, mask 0xfc00707f)
// wadd.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_LOOP
({
  vd = rs1 + vs2;
})
