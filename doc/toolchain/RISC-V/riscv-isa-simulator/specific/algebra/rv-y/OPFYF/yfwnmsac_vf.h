// yfwnmsac_yf (match 0xfc00502b, mask 0xfc00707f)
// yfwnmsac.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_VF_LOOP_WIDE
({
  vd = f32_mulAdd(f32(rs1.v ^ F32_SIGN), vs2, vd);
},
{
  vd = f64_mulAdd(f64(rs1.v ^ F64_SIGN), vs2, vd);
})
