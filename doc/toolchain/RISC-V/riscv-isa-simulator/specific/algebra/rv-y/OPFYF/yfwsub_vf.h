// yfwsub_yf (match 0xc800502b, mask 0xfc00707f)
// yfwsub.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_VF_LOOP_WIDE
({
  vd = f32_sub(vs2, rs1);
},
{
  vd = f64_sub(vs2, rs1);
})
