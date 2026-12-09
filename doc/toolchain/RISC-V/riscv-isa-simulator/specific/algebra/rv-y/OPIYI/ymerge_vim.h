// ymerge_yim (match 0x5c00302b, mask 0xfe00707f)
// ymerge.yim: ys2, simm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VI_MERGE_LOOP
({
  vd = use_first ? simm5 : vs2;
})
