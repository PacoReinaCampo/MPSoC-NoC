// wmv_w_x (match 0x5e00400b, mask 0xfff0707f)
// wmv.w.x: rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_MERGE_LOOP
({
  vd = rs1;
})
