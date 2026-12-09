// ymseq_yi (match 0x6000302b, mask 0xfc00707f)
// ymseq.yi: ym, ys2, simm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VI_LOOP_CMP
({
  res = simm5 == vs2;
})
