// ywsll_yx (match 0xd400402b, mask 0xfc00707f)
// ywsll.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vwsll.vx vd, vs2, zimm5, vm

#include "zvk_ext_macros.h"

require_zvbb;
VI_CHECK_DSS(false);

VI_ZVK_VX_WIDENING_ULOOP({
  const reg_t shift = (rs1 & ((2 * sew) - 1));
  vd_w = vs2_w << shift;
});
