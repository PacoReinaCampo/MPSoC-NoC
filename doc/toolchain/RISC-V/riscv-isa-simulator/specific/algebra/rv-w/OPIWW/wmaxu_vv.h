// wmaxu_ww (match 0x1800000b, mask 0xfc00707f)
// wmaxu.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_ULOOP
({
  if (vs1 >= vs2) {
    vd = vs1;
  } else {
    vd = vs2;
  }
})
