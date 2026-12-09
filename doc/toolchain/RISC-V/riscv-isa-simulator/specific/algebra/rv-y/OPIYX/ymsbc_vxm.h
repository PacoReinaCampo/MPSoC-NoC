// ymsbc_yxm (match 0x4c00402b, mask 0xfe00707f)
// ymsbc.yxm: ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_XI_LOOP_CARRY
({
  res = (((op_mask & vs2) - (op_mask & rs1) - carry) >> sew) & 0x1u;
})
