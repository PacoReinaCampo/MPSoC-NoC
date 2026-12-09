// wmv_w_i (match 0x5e00300b, mask 0xfff0707f)
// wmv.w.i: simm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_MERGE_LOOP
({
  vd = simm5;
})
