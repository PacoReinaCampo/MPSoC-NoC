// ymseq_yy (match 0x6000002b, mask 0xfc00707f)
// ymseq.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_LOOP_CMP
({
  res = vs2 == vs1;
})

