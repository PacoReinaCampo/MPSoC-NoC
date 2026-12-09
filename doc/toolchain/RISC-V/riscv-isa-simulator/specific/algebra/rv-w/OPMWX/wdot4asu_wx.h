// wdot4asu_wx (match 0xa800600b, mask 0xfc00707f)
// wdot4asu.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vqdotsu.vx vd, vs2, rs1, vm
#include "vdot4a_common.h"

require_extension(EXT_ZVDOT4A);
require(P.VU.vsew == e32);

VI_VX_LOOP
({
  VQDOT(rs1, vs2, uint8_t, int8_t);
  vd = (vd + result) & 0xffffffff;
})
