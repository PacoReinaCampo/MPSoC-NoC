// wfrec7_w (match 0x4c02900b, mask 0xfc0ff07f)
// wfrec7.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfclass.v vd, vs2, vm
VI_VFP_V_LOOP
({
  vd = VFP_UNARY_16(recip7, vs2);
},
{
  vd = f32_recip7(vs2);
},
{
  vd = f64_recip7(vs2);
})
