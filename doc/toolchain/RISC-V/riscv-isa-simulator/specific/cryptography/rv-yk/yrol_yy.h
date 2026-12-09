// yrol_yy (match 0x00005400005f, mask 0xfffffc00707f)
// yrol.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vrol.vv vd, vs2, vs1, vm

#include "zvk_ext_macros.h"

require_zvkb;

// 'mask' selects the low log2(vsew) bits of the shift amount,
// to limit the maximum shift to "vsew - 1" bits.
const reg_t mask = P.VU.vsew - 1;

VI_VV_ULOOP
({
  // For .vv, the shift amount comes from the vs1 element.
  const reg_t lshift = vs1 & mask;
  const reg_t rshift = (-lshift) & mask;
  vd = (vs2 << lshift) | (vs2 >> rshift);
})
