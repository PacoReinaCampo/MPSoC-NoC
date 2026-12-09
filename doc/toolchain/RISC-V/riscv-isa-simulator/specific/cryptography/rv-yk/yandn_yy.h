// yandn_yy (match 0x00000400005f, mask 0xfffffc00707f)
// yandn.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vandn.vv vd, vs2, vs1, vm

#include "zvk_ext_macros.h"

require_zvkb;

VI_VV_LOOP
({
  vd = vs2 & (~vs1);
})
