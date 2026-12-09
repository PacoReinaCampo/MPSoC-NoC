// wmv_w_w (match 0x5e00000b, mask 0xfff0707f)
// wmv.w.w: ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_MERGE_LOOP
({
  vd = vs1;
})
