// ydiv_yy (match 0x8400202b, mask 0xfc00707f)
// ydiv.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_LOOP
({
  if (vs1 == 0)
    vd = -1;
  else if (vs2 == (INT64_MIN >> (64 - sew)) && vs1 == -1)
    vd = vs2;
  else
    vd = vs2 / vs1;
})
