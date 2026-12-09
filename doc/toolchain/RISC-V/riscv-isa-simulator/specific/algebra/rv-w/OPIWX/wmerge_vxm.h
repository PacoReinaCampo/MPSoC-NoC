// wmerge_wxm (match 0x5c00400b, mask 0xfe00707f)
// wmerge.wxm: ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_MERGE_LOOP
({
  vd = use_first ? rs1 : vs2;
})
