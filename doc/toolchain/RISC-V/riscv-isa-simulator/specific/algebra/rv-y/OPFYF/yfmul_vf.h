// yfmul_yf (match 0x9000502b, mask 0xfc00707f)
// yfmul.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfmul.vf vd, vs2, rs1, vm
require_zvfbfa

VI_VFP_VF_LOOP
({
  vd = VFP_FP_OP_16(mul, vs2, rs1);
},
{
  vd = f32_mul(vs2, rs1);
},
{
  vd = f64_mul(vs2, rs1);
})
