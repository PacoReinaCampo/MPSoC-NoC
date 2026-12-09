// wsbc_wwm (match 0x4800000b, mask 0xfe00707f)
// wsbc.wwm: ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP_WITH_CARRY
({
  vd = (uint128_t)((op_mask & vs2) - (op_mask & vs1) - carry);
})
