// yfwredosum_ys (match 0xcc00102b, mask 0xfc00707f)
// yfwredosum.ys: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
bool is_propagate = false;
VI_VFP_VV_LOOP_WIDE_REDUCTION
({
  vd_0 = f32_add(vd_0, vs2);
},
{
  vd_0 = f64_add(vd_0, vs2);
})
