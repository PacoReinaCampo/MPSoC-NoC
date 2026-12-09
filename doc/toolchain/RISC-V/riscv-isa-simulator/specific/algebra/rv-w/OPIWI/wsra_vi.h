// wsra_wi (match 0xa400300b, mask 0xfc00707f)
// wsra.wi: wm, ws2, zimm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_LOOP
({
  vd = vs2 >> (insn.v_zimm5() & (sew - 1));
})
