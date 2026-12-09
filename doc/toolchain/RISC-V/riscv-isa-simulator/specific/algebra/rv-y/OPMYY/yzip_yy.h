// yzip_yy (match 0xf800202b, mask 0xfc00707f)
// yzip.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vzip.vv vd, vs1, vs2, vm

#include "zvzip_ext_macros.h"

require_zvzip;

VI_VZIP_VV_LOOP(i >> 1, i >> 1)
