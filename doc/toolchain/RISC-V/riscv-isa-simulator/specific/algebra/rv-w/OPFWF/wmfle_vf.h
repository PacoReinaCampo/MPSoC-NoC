// wmfle_wf (match 0x6400500b, mask 0xfc00707f)
// wmfle.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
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
