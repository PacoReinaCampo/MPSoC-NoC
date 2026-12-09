// ysll_yi (match 0x9400302b, mask 0xfc00707f)
// ysll.yi: ym, ys2, zimm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VI_ULOOP
({
  vd = vs2 << (zimm5 & (sew - 1));
})
