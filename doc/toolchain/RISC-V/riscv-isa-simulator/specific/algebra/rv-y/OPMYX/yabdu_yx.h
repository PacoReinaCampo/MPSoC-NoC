// yabdu_yx (match 0x5800602b, mask 0xfc00707f)
// yabdu.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vabdu.vx vd, vs2, rs1, vm

require_zvabd;

VI_VX_ULOOP
({
  vd = DO_ABDU(vs2, rs1);
})
