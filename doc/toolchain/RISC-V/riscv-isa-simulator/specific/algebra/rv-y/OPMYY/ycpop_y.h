// ycpop_y (match 0x4807202b, mask 0xfc0ff07f)
// ycpop.y: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vpopc.v vd, vs2

#include "zvk_ext_macros.h"

require_zvbb;

VI_V_ULOOP
({
  reg_t count = 0;
  for (std::size_t i = 0; i < P.VU.vsew; ++i) {
    if (1 & (vs2 >> i)) {
      count++;
    }
  }
  vd = count;
})
