// yclz_y (match 0x4806202b, mask 0xfc0ff07f)
// yclz.y: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vclz.v vd, vs2

#include "zvk_ext_macros.h"

require_zvbb;

VI_V_ULOOP
({
  unsigned int i = 0;
  for (; i < P.VU.vsew; ++i) {
    if (1 & (vs2 >> (P.VU.vsew - 1 - i))) {
      break;
    }
  }
  vd = i;
})
