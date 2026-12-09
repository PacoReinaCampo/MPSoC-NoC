// ymsle_yi (match 0x7400302b, mask 0xfc00707f)
// ymsle.yi: ym, ys2, simm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VI_LOOP_CMP
({
  res = vs2 <= simm5;
})
