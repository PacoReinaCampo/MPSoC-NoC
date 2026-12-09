// wandn_ww (match 0x00000400001f, mask 0xfffffc00707f)
// wandn.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vandn.vv vd, vs2, vs1, vm

#include "zvk_ext_macros.h"

require_zvkb;

VI_VV_LOOP
({
  vd = vs2 & (~vs1);
})
