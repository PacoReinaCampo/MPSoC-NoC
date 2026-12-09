// ymfle_yf (match 0x6400502b, mask 0xfc00707f)
// ymfle.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_VF_LOOP_CMP
({
  res = VFP_OP_16(le, vs2, rs1);
},
{
  res = f32_le(vs2, rs1);
},
{
  res = f64_le(vs2, rs1);
})
