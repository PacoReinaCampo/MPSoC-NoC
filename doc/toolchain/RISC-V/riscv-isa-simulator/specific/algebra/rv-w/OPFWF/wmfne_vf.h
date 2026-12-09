// wmfne_wf (match 0x7000500b, mask 0xfc00707f)
// wmfne.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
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
