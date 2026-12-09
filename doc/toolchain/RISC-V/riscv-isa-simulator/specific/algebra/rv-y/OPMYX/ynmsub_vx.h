// ynmsub_yx (match 0xac00602b, mask 0xfc00707f)
// ynmsub.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP
({
  vd = -(vd * rs1) + vs2;
})
