// ymulhu_yy (match 0x9000202b, mask 0xfc00707f)
// ymulhu.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require(p->extension_enabled('V') || P.VU.vsew < e64);

VI_VV_ULOOP
({
  vd = ((uint128_t)vs2 * vs1) >> sew;
})
