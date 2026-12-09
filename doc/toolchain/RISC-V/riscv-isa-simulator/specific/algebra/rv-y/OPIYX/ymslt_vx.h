// ymslt_yx (match 0x6c00402b, mask 0xfc00707f)
// ymslt.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP_CMP
({
  res = vs2 < rs1;
})
