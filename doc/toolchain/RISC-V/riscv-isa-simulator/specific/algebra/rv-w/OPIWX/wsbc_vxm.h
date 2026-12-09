// wsbc_wxm (match 0x4800400b, mask 0xfe00707f)
// wsbc.wxm: ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_XI_LOOP_WITH_CARRY
({
  vd = (uint128_t)((op_mask & vs2) - (op_mask & rs1) - carry);
})
