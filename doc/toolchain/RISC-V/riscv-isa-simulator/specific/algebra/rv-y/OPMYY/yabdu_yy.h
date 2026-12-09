// yabdu_yy (match 0x5800202b, mask 0xfc00707f)
// yabdu.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vabdu.vv vd, vs2, vs1, vm

require_zvabd;

VI_VV_ULOOP
({
  vd = DO_ABDU(vs2, vs1);
})
