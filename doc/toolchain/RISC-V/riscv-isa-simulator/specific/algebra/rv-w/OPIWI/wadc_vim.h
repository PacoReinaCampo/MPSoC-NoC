// wadc_wim (match 0x4000300b, mask 0xfe00707f)
// wadc.wim: ws2, simm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_XI_LOOP_WITH_CARRY
({
  vd = (uint128_t)((op_mask & simm5) + (op_mask & vs2) + carry);
})
