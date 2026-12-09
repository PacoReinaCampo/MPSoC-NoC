// wmulhu_ww (match 0x9000200b, mask 0xfc00707f)
// wmulhu.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require(p->extension_enabled('V') || P.VU.vsew < e64);

VI_VV_ULOOP
({
  vd = ((uint128_t)vs2 * vs1) >> sew;
})
