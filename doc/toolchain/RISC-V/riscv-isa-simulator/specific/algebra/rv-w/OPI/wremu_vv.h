// wremu_ww (match 0x8800200b, mask 0xfc00707f)
// wremu.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_ULOOP
({
  if (vs1 == 0)
    vd = vs2;
  else
    vd = vs2 % vs1;
})
