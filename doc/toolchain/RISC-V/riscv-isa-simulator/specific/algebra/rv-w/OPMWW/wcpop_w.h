// wcpop_w (match 0x4807200b, mask 0xfc0ff07f)
// wcpop.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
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
