// wfrsqrt7_w (match 0x4c02100b, mask 0xfc0ff07f)
// wfrsqrt7.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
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
