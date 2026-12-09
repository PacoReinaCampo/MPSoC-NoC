// yfmacc_yf (match 0xb000502b, mask 0xfc00707f)
// yfmacc.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');

require_zvfbfa

VI_VFP_VF_LOOP
({
  vd = VFP_MULADD_16(rs1, vs2, vd);
},
{
  vd = f32_mulAdd(rs1, vs2, vd);
},
{
  vd = f64_mulAdd(rs1, vs2, vd);
})
