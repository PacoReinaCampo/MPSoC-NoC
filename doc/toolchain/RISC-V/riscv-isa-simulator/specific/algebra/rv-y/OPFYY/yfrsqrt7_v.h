// yfrsqrt7_y (match 0x4c02102b, mask 0xfc0ff07f)
// yfrsqrt7.y: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfrsqrt7.v vd, vs2, vm
VI_VFP_V_LOOP
({
  vd = VFP_UNARY_16(rsqrte7, vs2);
},
{
  vd = f32_rsqrte7(vs2);
},
{
  vd = f64_rsqrte7(vs2);
})
