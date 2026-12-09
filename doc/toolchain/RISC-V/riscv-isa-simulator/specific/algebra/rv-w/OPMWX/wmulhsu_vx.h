// wmulhsu_wx (match 0x9800600b, mask 0xfc00707f)
// wmulhsu.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require(p->extension_enabled('V') || P.VU.vsew < e64);

VI_VX_SU_LOOP({
  vd = ((int128_t)vs2 * (uint128_t)rs1) >> sew;
})
