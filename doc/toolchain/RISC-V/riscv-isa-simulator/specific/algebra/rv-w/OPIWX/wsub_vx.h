// wsub_wx (match 0x0800400b, mask 0xfc00707f)
// wsub.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_LOOP
({
  vd = vs2 - rs1;
})
