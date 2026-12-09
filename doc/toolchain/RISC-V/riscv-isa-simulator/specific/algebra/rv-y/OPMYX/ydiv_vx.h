// ydiv_yx (match 0x8400602b, mask 0xfc00707f)
// ydiv.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP
({
  if (rs1 == 0)
    vd = -1;
  else if (vs2 == (INT64_MIN >> (64 - sew)) && rs1 == -1)
    vd = vs2;
  else
    vd = vs2 / rs1;
})
