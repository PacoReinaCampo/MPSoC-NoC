// yfwsub_wide_yy (match 0xd800102b, mask 0xfc00707f)
// yfwsub.wide.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_WV_LOOP_WIDE
({
  vd = f32_sub(vs2, vs1);
},
{
  vd = f64_sub(vs2, vs1);
})
