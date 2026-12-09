// ysra_yi (match 0xa400302b, mask 0xfc00707f)
// ysra.yi: ym, ys2, zimm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VI_LOOP
({
  vd = vs2 >> (insn.v_zimm5() & (sew - 1));
})
