// yfwmaccbf16_yf (match 0xec00502b, mask 0xfc00707f)
// yfwmaccbf16.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfwmaccbf16.vf vd, vs2, rs1
VI_VFP_BF16_VF_LOOP_WIDE
({
  vd = f32_mulAdd(rs1, vs2, vd);
})
