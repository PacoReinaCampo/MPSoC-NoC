// wssra_wi (match 0xac00300b, mask 0xfc00707f)
// wssra.wi: wm, ws2, zimm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_LOOP
({
  VRM xrm = P.VU.get_vround_mode();
  int sh = insn.v_zimm5() & (sew - 1);
  int128_t val = vs2;

  INT_ROUNDING(val, xrm, sh);
  vd = val >> sh;
})
