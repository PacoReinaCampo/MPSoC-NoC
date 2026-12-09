// wmerge_wim (match 0x5c00300b, mask 0xfe00707f)
// wmerge.wim: ws2, simm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_MERGE_LOOP
({
  vd = use_first ? simm5 : vs2;
})
