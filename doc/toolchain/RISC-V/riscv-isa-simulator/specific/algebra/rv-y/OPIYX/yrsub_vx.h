// yrsub_yx (match 0x0c00402b, mask 0xfc00707f)
// yrsub.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP
({
  vd = rs1 - vs2;
})
