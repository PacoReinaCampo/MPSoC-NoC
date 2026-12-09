// ydot4au_yy (match 0xa000202b, mask 0xfc00707f)
// ydot4au.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vqdotu.vv vd, vs2, vs1, vm
#include "vdot4a_common.h"

require_extension(EXT_ZVDOT4A);
require(P.VU.vsew == e32);

VI_VV_LOOP
({
  VQDOT(vs1, vs2, uint8_t, uint8_t);
  vd = (vd + result) & 0xffffffff;
})
