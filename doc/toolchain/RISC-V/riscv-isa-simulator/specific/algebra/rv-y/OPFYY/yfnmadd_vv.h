// yfnmadd_yy (match 0xa400102b, mask 0xfc00707f)
// yfnmadd.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfnmadd: vd[i] = -(vd[i] * vs1[i]) - vs2[i]

require_zvfbfa

VI_VFP_VV_LOOP
({
  vd = VFP_MULADD_16(f16(vd.v ^ F16_SIGN), vs1, f16(vs2.v ^ F16_SIGN));
},
{
  vd = f32_mulAdd(f32(vd.v ^ F32_SIGN), vs1, f32(vs2.v ^ F32_SIGN));
},
{
  vd = f64_mulAdd(f64(vd.v ^ F64_SIGN), vs1, f64(vs2.v ^ F64_SIGN));
})
