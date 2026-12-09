// yfmul_yy (match 0x9000102b, mask 0xfc00707f)
// yfmul.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfmul.vv vd, vs1, vs2, vm
require_zvfbfa

VI_VFP_VV_LOOP
({
  vd = VFP_FP_OP_16(mul, vs1, vs2);
},
{
  vd = f32_mul(vs1, vs2);
},
{
  vd = f64_mul(vs1, vs2);
})
