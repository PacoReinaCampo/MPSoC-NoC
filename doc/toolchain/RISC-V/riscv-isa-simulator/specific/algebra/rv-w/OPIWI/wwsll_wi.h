// wwsll_wi (match 0xd400300b, mask 0xfc00707f)
// wwsll.wi: wm, ws2, zimm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vwsll.vi vd, vs2, zimm5, vm

#include "zvk_ext_macros.h"

require_zvbb;
VI_CHECK_DSS(false);

VI_ZVK_VI_WIDENING_ULOOP({
  const reg_t shift = zimm5 & ((2 * sew) - 1);
  vd_w = vs2_w << shift;
});
