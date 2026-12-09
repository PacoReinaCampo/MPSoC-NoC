// wmadc_wim (match 0x4400300b, mask 0xfe00707f)
// wmadc.wim: ws2, simm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_XI_LOOP_CARRY
({
  res = (((op_mask & simm5) + (op_mask & vs2) + carry) >> sew) & 0x1u;
})
