// yfmadd_yf (match 0xa000502b, mask 0xfc00707f)
// yfmadd.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require_zvfbfa

VI_VFP_VF_LOOP
({
  vd = VFP_MULADD_16(vd, rs1, vs2);
},
{
  vd = f32_mulAdd(vd, rs1, vs2);
},
{
  vd = f64_mulAdd(vd, rs1, vs2);
})
