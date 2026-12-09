// wmseq_wx (match 0x6000400b, mask 0xfc00707f)
// wmseq.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_LOOP_CMP
({
  res = rs1 == vs2;
})
