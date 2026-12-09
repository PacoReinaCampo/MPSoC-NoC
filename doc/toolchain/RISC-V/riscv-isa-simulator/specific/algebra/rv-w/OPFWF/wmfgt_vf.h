// wmfgt_wf (match 0x7400500b, mask 0xfc00707f)
// wmfgt.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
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
