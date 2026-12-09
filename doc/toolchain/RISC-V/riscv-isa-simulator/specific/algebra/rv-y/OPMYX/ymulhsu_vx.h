// ymulhsu_yx (match 0x9800602b, mask 0xfc00707f)
// ymulhsu.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require(p->extension_enabled('V') || P.VU.vsew < e64);

VI_VX_SU_LOOP({
  vd = ((int128_t)vs2 * (uint128_t)rs1) >> sew;
})
