// wmulhu_wx (match 0x9000600b, mask 0xfc00707f)
// wmulhu.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require(p->extension_enabled('V') || P.VU.vsew < e64);

VI_VX_ULOOP
({
  vd = ((uint128_t)vs2 * rs1) >> sew;
})
