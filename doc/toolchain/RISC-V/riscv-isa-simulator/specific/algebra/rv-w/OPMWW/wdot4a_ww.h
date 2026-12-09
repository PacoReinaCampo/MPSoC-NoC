// wdot4a_ww (match 0xb000200b, mask 0xfc00707f)
// wdot4a.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vqdot.vv vd, vs2, vs1, vm
#include "vdot4a_common.h"

require_extension(EXT_ZVDOT4A);
require(P.VU.vsew == e32);

VI_VV_LOOP
({
  VQDOT(vs1, vs2, int8_t, int8_t);
  vd = (vd + result) & 0xffffffff;
})
