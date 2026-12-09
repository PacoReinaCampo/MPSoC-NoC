// yadc_yim (match 0x4000302b, mask 0xfe00707f)
// yadc.yim: ys2, simm5, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_XI_LOOP_WITH_CARRY
({
  vd = (uint128_t)((op_mask & simm5) + (op_mask & vs2) + carry);
})
