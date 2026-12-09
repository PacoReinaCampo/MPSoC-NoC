// wxor_ww (match 0x2c00000b, mask 0xfc00707f)
// wxor.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP
({
  vd = vs1 ^ vs2;
})
