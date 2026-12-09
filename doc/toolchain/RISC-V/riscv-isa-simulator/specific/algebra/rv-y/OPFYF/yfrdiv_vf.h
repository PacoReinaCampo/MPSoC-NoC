// yfrdiv_yf (match 0x8400502b, mask 0xfc00707f)
// yfrdiv.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_NON_ALTFMT_INSN

VI_VFP_VF_LOOP
({
  vd = f16_div(rs1, vs2);
},
{
  vd = f32_div(rs1, vs2);
},
{
  vd = f64_div(rs1, vs2);
})
