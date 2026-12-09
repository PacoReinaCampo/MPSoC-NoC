// wzip_ww (match 0xf800200b, mask 0xfc00707f)
// wzip.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vzip.vv vd, vs1, vs2, vm

#include "zvzip_ext_macros.h"

require_zvzip;

VI_VZIP_VV_LOOP(i >> 1, i >> 1)
