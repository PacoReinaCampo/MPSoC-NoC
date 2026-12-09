// wfmerge_wfm (match 0x5c00500b, mask 0xfe00707f)
// wfmerge.wfm: ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VF_MERGE_LOOP({
  vd = use_first ? rs1 : vs2;
})
