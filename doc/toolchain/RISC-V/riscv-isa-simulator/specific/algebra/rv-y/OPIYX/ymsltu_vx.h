// ymsltu_yx (match 0x6800402b, mask 0xfc00707f)
// ymsltu.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_ULOOP_CMP
({
  res = vs2 < rs1;
})
