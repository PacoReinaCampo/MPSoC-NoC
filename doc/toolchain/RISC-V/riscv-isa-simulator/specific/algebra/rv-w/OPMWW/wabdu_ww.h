// wabdu_ww (match 0x5800200b, mask 0xfc00707f)
// wabdu.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vabdu.vv vd, vs2, vs1, vm

require_zvabd;

VI_VV_ULOOP
({
  vd = DO_ABDU(vs2, vs1);
})
