// ymerge_yxm (match 0x5c00402b, mask 0xfe00707f)
// ymerge.yxm: ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_MERGE_LOOP
({
  vd = use_first ? rs1 : vs2;
})
