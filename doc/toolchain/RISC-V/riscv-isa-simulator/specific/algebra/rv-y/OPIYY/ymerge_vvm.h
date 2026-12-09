// ymerge_yym (match 0x5c00002b, mask 0xfe00707f)
// ymerge.yym: ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_MERGE_LOOP
({
  vd = use_first ? vs1 : vs2;
})
