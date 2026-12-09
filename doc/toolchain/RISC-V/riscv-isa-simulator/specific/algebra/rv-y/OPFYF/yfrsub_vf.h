// yfrsub_yf (match 0x9c00502b, mask 0xfc00707f)
// yfrsub.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfsub.vf vd, vs2, rs1
VI_VFP_VF_LOOP
({
  vd = VFP_FP_OP_16(sub, rs1, vs2);
},
{
  vd = f32_sub(rs1, vs2);
},
{
  vd = f64_sub(rs1, vs2);
})
