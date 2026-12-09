// yfdiv_yy (match 0x8000102b, mask 0xfc00707f)
// yfdiv.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_NON_ALTFMT_INSN

VI_VFP_VV_LOOP
({
  vd = f16_div(vs2, vs1);
},
{
  vd = f32_div(vs2, vs1);
},
{
  vd = f64_div(vs2, vs1);
})
