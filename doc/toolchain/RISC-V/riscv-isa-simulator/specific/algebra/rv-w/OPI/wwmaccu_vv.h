// wwmaccu_ww (match 0xf000200b, mask 0xfc00707f)
// wwmaccu.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_CHECK_DSS(true);
VI_VV_LOOP_WIDEN
({
  VI_WIDE_OP_AND_ASSIGN(vs2, vs1, vd_w, *, +, uint);
})
