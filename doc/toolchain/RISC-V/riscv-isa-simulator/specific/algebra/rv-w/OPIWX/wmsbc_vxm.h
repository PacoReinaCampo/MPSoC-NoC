// wmsbc_wxm (match 0x4c00400b, mask 0xfe00707f)
// wmsbc.wxm: ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_XI_LOOP_CARRY
({
  res = (((op_mask & vs2) - (op_mask & rs1) - carry) >> sew) & 0x1u;
})
