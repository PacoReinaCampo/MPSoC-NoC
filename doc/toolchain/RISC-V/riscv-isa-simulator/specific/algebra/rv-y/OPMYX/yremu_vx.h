// yremu_yx (match 0x8800602b, mask 0xfc00707f)
// yremu.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_ULOOP
({
  if (rs1 == 0)
    vd = vs2;
  else
    vd = vs2 % rs1;
})
