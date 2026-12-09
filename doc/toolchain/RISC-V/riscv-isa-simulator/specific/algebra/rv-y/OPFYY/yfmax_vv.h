// yfmax_yy (match 0x1800102b, mask 0xfc00707f)
// yfmax.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfmax

require_zvfbfa

VI_VFP_VV_LOOP
({
  vd = VFP_FP_OP_16(max, vs2, vs1);
},
{
  vd = f32_max(vs2, vs1);
},
{
  vd = f64_max(vs2, vs1);
})
