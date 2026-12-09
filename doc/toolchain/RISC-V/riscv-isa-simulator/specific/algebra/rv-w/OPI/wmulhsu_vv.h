// wmulhsu_ww (match 0x9800200b, mask 0xfc00707f)
// wmulhsu.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require(p->extension_enabled('V') || P.VU.vsew < e64);

VI_VV_SU_LOOP({
  vd = ((int128_t)vs2 * (uint128_t)vs1) >> sew;
})
