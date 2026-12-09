// wfmv_w_f (match 0x5e00500b, mask 0xfff0707f)
// wfmv.w.f: rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VF_MERGE_LOOP({
  vd = rs1;
})
