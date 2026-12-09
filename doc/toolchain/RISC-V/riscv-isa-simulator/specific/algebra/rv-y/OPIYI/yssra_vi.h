// yssra_yi (match 0xac00302b, mask 0xfc00707f)
// yssra.yi: ym, ys2, zimm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VI_LOOP
({
  VRM xrm = P.VU.get_vround_mode();
  int sh = insn.v_zimm5() & (sew - 1);
  int128_t val = vs2;

  INT_ROUNDING(val, xrm, sh);
  vd = val >> sh;
})
