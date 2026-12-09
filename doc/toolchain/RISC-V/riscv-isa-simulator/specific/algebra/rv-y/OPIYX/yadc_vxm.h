// yadc_yxm (match 0x4000402b, mask 0xfe00707f)
// yadc.yxm: ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_XI_LOOP_WITH_CARRY
({
  vd = (uint128_t)((op_mask & rs1) + (op_mask & vs2) + carry);
})
