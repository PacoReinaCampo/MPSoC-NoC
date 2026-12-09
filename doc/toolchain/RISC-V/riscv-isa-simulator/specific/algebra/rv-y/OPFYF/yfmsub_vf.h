// yfmsub_yf (match 0xa800502b, mask 0xfc00707f)
// yfmsub.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfmsub: vd[i] = +(vd[i] * f[rs1]) - vs2[i]

require_zvfbfa

VI_VFP_VF_LOOP
({
  vd = VFP_MULADD_16(vd, rs1, f16(vs2.v ^ F16_SIGN));
},
{
  vd = f32_mulAdd(vd, rs1, f32(vs2.v ^ F32_SIGN));
},
{
  vd = f64_mulAdd(vd, rs1, f64(vs2.v ^ F64_SIGN));
})
