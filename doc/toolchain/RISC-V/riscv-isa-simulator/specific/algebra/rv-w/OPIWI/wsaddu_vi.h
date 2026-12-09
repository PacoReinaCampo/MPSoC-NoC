// wsaddu_wi (match 0x8000300b, mask 0xfc00707f)
// wsaddu.wi: wm, ws2, simm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_ULOOP
({
  bool sat = false;
  vd = vs2 + (insn.v_simm5() & (UINT64_MAX >> (64 - P.VU.vsew)));

  sat = vd < vs2;
  vd |= -(vd < vs2);

  P_SET_OV(sat);
})
