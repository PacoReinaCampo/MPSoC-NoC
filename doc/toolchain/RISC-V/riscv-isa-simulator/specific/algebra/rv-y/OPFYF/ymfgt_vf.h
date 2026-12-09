// ymfgt_yf (match 0x7400502b, mask 0xfc00707f)
// ymfgt.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_VF_LOOP_CMP
({
  res = VFP_OP_16(lt, rs1, vs2);
},
{
  res = f32_lt(rs1, vs2);
},
{
  res = f64_lt(rs1, vs2);
})
