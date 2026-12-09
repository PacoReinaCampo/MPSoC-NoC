// wredand_ws (match 0x0400200b, mask 0xfc00707f)
// wredand.ws: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP_REDUCTION
({
  vd_0_res &= vs2;
})
