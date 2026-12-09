// wmacc_ww (match 0xb400200b, mask 0xfc00707f)
// wmacc.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP
({
  vd = vs1 * vs2 + vd;
})
