// ymadc_yim (match 0x4400302b, mask 0xfe00707f)
// ymadc.yim: ys2, simm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_XI_LOOP_CARRY
({
  res = (((op_mask & simm5) + (op_mask & vs2) + carry) >> sew) & 0x1u;
})
