// ydot4a_yx (match 0xb000602b, mask 0xfc00707f)
// ydot4a.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vqdot.vx vd, vs2, rs1, vm
#include "vdot4a_common.h"

require_extension(EXT_ZVDOT4A);
require(P.VU.vsew == e32);

VI_VX_LOOP
({
  VQDOT(rs1, vs2, int8_t, int8_t);
  vd = (vd + result) & 0xffffffff;
})
