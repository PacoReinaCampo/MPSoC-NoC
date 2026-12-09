// wmul_ww (match 0x9400200b, mask 0xfc00707f)
// wmul.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP
({
  vd = vs2 * vs1;
})
