// wwsll_wx (match 0xd400400b, mask 0xfc00707f)
// wwsll.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vwsll.vx vd, vs2, zimm5, vm

#include "zvk_ext_macros.h"

require_zvbb;
VI_CHECK_DSS(false);

VI_ZVK_VX_WIDENING_ULOOP({
  const reg_t shift = (rs1 & ((2 * sew) - 1));
  vd_w = vs2_w << shift;
});
