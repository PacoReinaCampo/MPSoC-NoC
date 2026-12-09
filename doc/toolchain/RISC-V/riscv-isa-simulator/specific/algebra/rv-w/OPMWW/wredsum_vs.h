// wredsum_ws (match 0x0000200b, mask 0xfc00707f)
// wredsum.ws: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP_REDUCTION
({
  vd_0_res += vs2;
})
