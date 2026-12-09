// ymsleu_yi (match 0x7000302b, mask 0xfc00707f)
// ymsleu.yi: ym, ys2, simm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VI_ULOOP_CMP
({
  res = vs2 <= (insn.v_simm5() & (UINT64_MAX >> (64 - P.VU.vsew)));
})
