// yfadd_yy (match 0x0000102b, mask 0xfc00707f)
// yfadd.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfadd.vv vd, vs2, vs1
require_zvfbfa

VI_VFP_VV_LOOP
({
  vd = VFP_FP_OP_16(add, vs2, vs1);
},
{
  vd = f32_add(vs1, vs2);
},
{
  vd = f64_add(vs1, vs2);
})
