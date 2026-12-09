// wrem_ww (match 0x8c00200b, mask 0xfc00707f)
// wrem.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP
({
  if (vs1 == 0)
    vd = vs2;
  else if (vs2 == -(((intmax_t)1) << (sew - 1)) && vs1 == -1)
    vd = 0;
  else {
    vd = vs2 % vs1;
  }
})
