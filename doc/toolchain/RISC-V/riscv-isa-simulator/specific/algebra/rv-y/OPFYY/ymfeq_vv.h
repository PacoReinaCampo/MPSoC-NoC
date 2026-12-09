// ymfeq_yy (match 0x6000102b, mask 0xfc00707f)
// ymfeq.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require_zvfbfa

VI_VFP_VV_LOOP_CMP
({
  res = VFP_OP_16(eq, vs2, vs1);
},
{
  res = f32_eq(vs2, vs1);
},
{
  res = f64_eq(vs2, vs1);
})
