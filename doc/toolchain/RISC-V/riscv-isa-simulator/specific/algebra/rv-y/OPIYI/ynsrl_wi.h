// ynsrl_wide_yi (match 0xb000302b, mask 0xfc00707f)
// ynsrl.wide.yi: ym, ys2, zimm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VI_LOOP_NSHIFT
({
  vd = vs2_u >> (zimm5 & (sew * 2 - 1));
})
