// ysub_yx (match 0x0800402b, mask 0xfc00707f)
// ysub.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP
({
  vd = vs2 - rs1;
})
