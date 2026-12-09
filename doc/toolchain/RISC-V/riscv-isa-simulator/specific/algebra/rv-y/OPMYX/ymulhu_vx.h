// ymulhu_yx (match 0x9000602b, mask 0xfc00707f)
// ymulhu.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require(p->extension_enabled('V') || P.VU.vsew < e64);

VI_VX_ULOOP
({
  vd = ((uint128_t)vs2 * rs1) >> sew;
})
