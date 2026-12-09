// yfmin_yy (match 0x1000102b, mask 0xfc00707f)
// yfmin.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfmin vd, vs2, vs1

require_zvfbfa

VI_VFP_VV_LOOP
({
  vd = VFP_FP_OP_16(min, vs2, vs1);
},
{
  vd = f32_min(vs2, vs1);
},
{
  vd = f64_min(vs2, vs1);
})
