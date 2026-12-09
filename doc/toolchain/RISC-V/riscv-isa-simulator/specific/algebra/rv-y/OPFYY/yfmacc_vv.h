// yfmacc_yy (match 0xb000102b, mask 0xfc00707f)
// yfmacc.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');

require_zvfbfa

VI_VFP_VV_LOOP
({
  vd = VFP_MULADD_16(vs1, vs2, vd);
},
{
  vd = f32_mulAdd(vs1, vs2, vd);
},
{
  vd = f64_mulAdd(vs1, vs2, vd);
})
