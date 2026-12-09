// wandn_wx (match 0x00000400401f, mask 0xfffffc00707f)
// wandn.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vandn.vx vd, vs2, rs1, vm

#include "zvk_ext_macros.h"

require_zvkb;

VI_VX_LOOP
({
  vd = vs2 & (~rs1);
})
