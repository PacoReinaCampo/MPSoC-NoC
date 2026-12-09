// wdot4au_ww (match 0xa000200b, mask 0xfc00707f)
// wdot4au.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vqdotu.vv vd, vs2, vs1, vm
#include "vdot4a_common.h"

require_extension(EXT_ZVDOT4A);
require(P.VU.vsew == e32);

VI_VV_LOOP
({
  VQDOT(vs1, vs2, uint8_t, uint8_t);
  vd = (vd + result) & 0xffffffff;
})
