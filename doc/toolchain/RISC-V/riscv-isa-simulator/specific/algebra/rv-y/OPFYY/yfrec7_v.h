// yfrec7_y (match 0x4c02902b, mask 0xfc0ff07f)
// yfrec7.y: ym, ys2, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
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
