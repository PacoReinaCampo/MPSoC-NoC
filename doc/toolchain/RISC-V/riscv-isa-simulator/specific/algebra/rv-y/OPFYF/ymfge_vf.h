// ymfge_yf (match 0x7c00502b, mask 0xfc00707f)
// ymfge.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_VF_LOOP_CMP
({
  res = VFP_OP_16(le, rs1, vs2);
},
{
  res = f32_le(rs1, vs2);
},
{
  res = f64_le(rs1, vs2);
})
