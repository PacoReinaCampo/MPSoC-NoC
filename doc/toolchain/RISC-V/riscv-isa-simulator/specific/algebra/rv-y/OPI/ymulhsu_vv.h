// ymulhsu_yy (match 0x9800202b, mask 0xfc00707f)
// ymulhsu.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require(p->extension_enabled('V') || P.VU.vsew < e64);

VI_VV_SU_LOOP({
  vd = ((int128_t)vs2 * (uint128_t)vs1) >> sew;
})
