// ymflt_yf (match 0x6c00502b, mask 0xfc00707f)
// ymflt.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_VF_LOOP_CMP
({
  res = VFP_OP_16(lt, vs2, rs1);
},
{
  res = f32_lt(vs2, rs1);
},
{
  res = f64_lt(vs2, rs1);
})
