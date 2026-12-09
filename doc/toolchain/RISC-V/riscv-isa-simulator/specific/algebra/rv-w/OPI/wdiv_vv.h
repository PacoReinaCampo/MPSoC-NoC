// wdiv_ww (match 0x8400200b, mask 0xfc00707f)
// wdiv.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP
({
  if (vs1 == 0)
    vd = -1;
  else if (vs2 == (INT64_MIN >> (64 - sew)) && vs1 == -1)
    vd = vs2;
  else
    vd = vs2 / vs1;
})
