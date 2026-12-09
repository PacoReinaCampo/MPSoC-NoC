// yctz_y (match 0x4806a02b, mask 0xfc0ff07f)
// yctz.y: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vctz.v vd, vs2

#include "zvk_ext_macros.h"

require_zvbb;

VI_V_ULOOP
({
  unsigned int i = 0;
  for (; i < P.VU.vsew; ++i) {
    if (1 & (vs2 >> i)) {
      break;
    }
  }
  vd = i;
})
