// wpairo_ww (match 0x3c00200b, mask 0xfc00707f)
// wpairo.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vunzipo.vv vd, vs1, vs2, vm

#include "zvzip_ext_macros.h"

require_zvzip;

VI_VPAIR_VV_LOOP(i, i + 1)
