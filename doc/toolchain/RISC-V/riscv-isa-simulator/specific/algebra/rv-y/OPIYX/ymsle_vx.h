// ymsle_yx (match 0x7400402b, mask 0xfc00707f)
// ymsle.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP_CMP
({
  res = vs2 <= rs1;
})
