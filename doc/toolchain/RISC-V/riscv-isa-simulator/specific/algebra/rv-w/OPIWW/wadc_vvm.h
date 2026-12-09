// wadc_wwm (match 0x4000000b, mask 0xfe00707f)
// wadc.wwm: ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP_WITH_CARRY
({
  vd = (uint128_t)((op_mask & vs1) + (op_mask & vs2) + carry);
})
