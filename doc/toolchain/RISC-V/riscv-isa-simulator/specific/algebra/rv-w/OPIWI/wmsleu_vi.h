// wmsleu_wi (match 0x7000300b, mask 0xfc00707f)
// wmsleu.wi: wm, ws2, simm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_ULOOP_CMP
({
  res = vs2 <= (insn.v_simm5() & (UINT64_MAX >> (64 - P.VU.vsew)));
})
