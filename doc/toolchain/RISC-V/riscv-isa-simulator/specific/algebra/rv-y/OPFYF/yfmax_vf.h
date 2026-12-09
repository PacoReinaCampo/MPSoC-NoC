// yfmax_yf (match 0x1800502b, mask 0xfc00707f)
// yfmax.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfmax

require_zvfbfa

VI_VFP_VF_LOOP
({
  vd = VFP_FP_OP_16(max, vs2, rs1);
},
{
  vd = f32_max(vs2, rs1);
},
{
  vd = f64_max(vs2, rs1);
})
