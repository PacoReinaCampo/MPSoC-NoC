// wnmsac_ww (match 0xbc00200b, mask 0xfc00707f)
// wnmsac.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP
({
  vd = -(vs1 * vs2) + vd;
})
