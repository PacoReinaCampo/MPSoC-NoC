// wdot4aus_wx (match 0xb800600b, mask 0xfc00707f)
// wdot4aus.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vqdotus.vx vd, vs2, rs1, vm
#include "vdot4a_common.h"

require_extension(EXT_ZVDOT4A);
require(P.VU.vsew == e32);

VI_VX_LOOP
({
  VQDOT(rs1, vs2, int8_t, uint8_t);
  vd = (vd + result) & 0xffffffff;
})
