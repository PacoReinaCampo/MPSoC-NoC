// ymadc_yym (match 0x4400002b, mask 0xfe00707f)
// ymadc.yym: ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VV_LOOP_CARRY
({
  res = (((op_mask & vs1) + (op_mask & vs2) + carry) >> sew) & 0x1u;
})
