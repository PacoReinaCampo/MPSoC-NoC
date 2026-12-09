// ymseq_yx (match 0x6000402b, mask 0xfc00707f)
// ymseq.yx: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VX_LOOP_CMP
({
  res = rs1 == vs2;
})
