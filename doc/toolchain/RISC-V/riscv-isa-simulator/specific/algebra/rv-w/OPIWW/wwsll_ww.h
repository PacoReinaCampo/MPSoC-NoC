// wwsll_ww (match 0xd400000b, mask 0xfc00707f)
// wwsll.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vwsll.vv vd, vs2, zimm5, vm

#include "zvk_ext_macros.h"

require_zvbb;
VI_CHECK_DSS(true);

VI_ZVK_VV_WIDENING_ULOOP({
  const reg_t shift = (vs1 & ((2 * sew) - 1));
  vd_w = vs2_w << shift;
});
