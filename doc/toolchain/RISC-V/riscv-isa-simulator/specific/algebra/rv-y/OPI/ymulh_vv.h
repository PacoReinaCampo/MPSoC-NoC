// ymulh_yy (match 0x9c00202b, mask 0xfc00707f)
// ymulh.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require(p->extension_enabled('V') || P.VU.vsew < e64);

VI_VV_LOOP
({
  vd = ((int128_t)vs2 * vs1) >> sew;
})
