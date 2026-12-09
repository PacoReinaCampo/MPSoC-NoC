// wmerge_wwm (match 0x5c00000b, mask 0xfe00707f)
// wmerge.wwm: ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_MERGE_LOOP
({
  vd = use_first ? vs1 : vs2;
})
