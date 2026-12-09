// yfmerge_yfm (match 0x5c00502b, mask 0xfe00707f)
// yfmerge.yfm: ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VF_MERGE_LOOP({
  vd = use_first ? rs1 : vs2;
})
