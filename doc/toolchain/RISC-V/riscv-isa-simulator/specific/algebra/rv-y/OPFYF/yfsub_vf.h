// yfsub_yf (match 0x0800502b, mask 0xfc00707f)
// yfsub.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfsub.vf vd, vs2, rs1
require_zvfbfa

VI_VFP_VF_LOOP
({
  vd = VFP_FP_OP_16(sub, vs2, rs1);
},
{
  vd = f32_sub(vs2, rs1);
},
{
  vd = f64_sub(vs2, rs1);
})
