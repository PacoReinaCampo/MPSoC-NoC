// yor_yi (match 0x2800302b, mask 0xfc00707f)
// yor.yi: ym, ys2, simm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VI_LOOP
({
  vd = simm5 | vs2;
})
