// yfwmul_yy (match 0xe000102b, mask 0xfc00707f)
// yfwmul.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_VV_LOOP_WIDE
({
  vd = f32_mul(vs2, vs1);
},
{
  vd = f64_mul(vs2, vs1);
})
