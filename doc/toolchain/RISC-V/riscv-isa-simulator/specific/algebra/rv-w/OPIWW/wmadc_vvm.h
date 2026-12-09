// wmadc_wwm (match 0x4400000b, mask 0xfe00707f)
// wmadc.wwm: ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VV_LOOP_CARRY
({
  res = (((op_mask & vs1) + (op_mask & vs2) + carry) >> sew) & 0x1u;
})
