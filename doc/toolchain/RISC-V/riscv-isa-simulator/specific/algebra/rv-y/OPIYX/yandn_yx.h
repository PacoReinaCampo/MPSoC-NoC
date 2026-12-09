// yandn_yx (match 0x0400402b, mask 0xfc00707f)
// yandn.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vandn.vx vd, vs2, rs1, vm

#include "zvk_ext_macros.h"

require_zvkb;

VI_VX_LOOP
({
  vd = vs2 & (~rs1);
})
