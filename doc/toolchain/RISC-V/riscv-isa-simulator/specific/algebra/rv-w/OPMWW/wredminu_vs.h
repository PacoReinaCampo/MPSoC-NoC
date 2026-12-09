// wredminu_ws (match 0x1000200b, mask 0xfc00707f)
// wredminu.ws: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_ULOOP_REDUCTION
({
  vd_0_res = (vd_0_res <= vs2) ? vd_0_res : vs2;
})
