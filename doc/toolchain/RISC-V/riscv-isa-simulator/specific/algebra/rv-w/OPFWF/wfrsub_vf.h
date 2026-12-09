// wfrsub_wf (match 0x9c00500b, mask 0xfc00707f)
// wfrsub.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfsub.vf vd, vs2, rs1
VI_VFP_VF_LOOP
({
  vd = VFP_FP_OP_16(sub, rs1, vs2);
},
{
  vd = f32_sub(rs1, vs2);
},
{
  vd = f64_sub(rs1, vs2);
})
