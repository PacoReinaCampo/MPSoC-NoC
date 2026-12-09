// wabdu_wx (match 0x5800600b, mask 0xfc00707f)
// wabdu.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vabdu.vx vd, vs2, rs1, vm

require_zvabd;

VI_VX_ULOOP
({
  vd = DO_ABDU(vs2, rs1);
})
