// wmsleu_ww (match 0x7000000b, mask 0xfc00707f)
// wmsleu.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_ULOOP_CMP
({
  res = vs2 <= vs1;
})
