// wmsne_ww (match 0x6400000b, mask 0xfc00707f)
// wmsne.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP_CMP
({
  res = vs2 != vs1;
})
