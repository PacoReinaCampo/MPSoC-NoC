// yunzipo_y (match 0x4807a02b, mask 0xfc0ff07f)
// yunzipo.y: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vunzipo.v vd, vs2, vm

#include "zvzip_ext_macros.h"

require_zvzip;

VI_VUNZIP_V_LOOP((i << 1) + 1)
