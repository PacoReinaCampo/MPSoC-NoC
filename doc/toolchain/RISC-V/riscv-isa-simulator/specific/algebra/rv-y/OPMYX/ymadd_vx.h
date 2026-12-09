// ymadd_yx (match 0xa400602b, mask 0xfc00707f)
// ymadd.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP
({
  vd = vd * rs1 + vs2;
})
