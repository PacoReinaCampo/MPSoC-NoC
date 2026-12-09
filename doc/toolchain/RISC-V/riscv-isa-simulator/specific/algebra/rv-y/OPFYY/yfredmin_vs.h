// yfredmin_ys (match 0x1400102b, mask 0xfc00707f)
// yfredmin.ys: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
bool is_propagate = false;
VI_VFP_VV_LOOP_REDUCTION
({
  vd_0 = f16_min(vd_0, vs2);
},
{
  vd_0 = f32_min(vd_0, vs2);
},
{
  vd_0 = f64_min(vd_0, vs2);
})
