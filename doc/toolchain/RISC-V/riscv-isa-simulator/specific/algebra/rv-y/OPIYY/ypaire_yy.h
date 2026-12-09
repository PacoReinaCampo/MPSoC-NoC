// ypaire_yy (match 0x3c00002b, mask 0xfc00707f)
// ypaire.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vunzipe.vv vd, vs1, vs2, vm

#include "zvzip_ext_macros.h"

require_zvzip;

VI_VPAIR_VV_LOOP(i - 1, i)
