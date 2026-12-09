// ymfne_yf (match 0x7000502b, mask 0xfc00707f)
// ymfne.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_VF_LOOP_CMP
({
  res = !VFP_OP_16(eq, vs2, rs1);
},
{
  res = !f32_eq(vs2, rs1);
},
{
  res = !f64_eq(vs2, rs1);
})
