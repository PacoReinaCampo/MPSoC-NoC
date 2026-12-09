// wwredsumu_ws (match 0xc000000b, mask 0xfc00707f)
// wwredsumu.ws: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_ULOOP_WIDE_REDUCTION
({
  vd_0_res += vs2;
})
