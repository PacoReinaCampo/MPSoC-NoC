// ymul_yx (match 0x9400602b, mask 0xfc00707f)
// ymul.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP
({
  vd = vs2 * rs1;
})
