// wunzipo_w (match 0x4807a00b, mask 0xfc0ff07f)
// wunzipo.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vunzipo.v vd, vs2, vm

#include "zvzip_ext_macros.h"

require_zvzip;

VI_VUNZIP_V_LOOP((i << 1) + 1)
