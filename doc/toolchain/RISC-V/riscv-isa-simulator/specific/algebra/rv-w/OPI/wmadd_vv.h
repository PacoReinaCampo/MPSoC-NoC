// wmadd_ww (match 0xa400200b, mask 0xfc00707f)
// wmadd.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP
({
  vd = vd * vs1 + vs2;
})
