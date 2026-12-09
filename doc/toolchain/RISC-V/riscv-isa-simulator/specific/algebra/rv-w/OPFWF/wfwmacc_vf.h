// wfwmacc_wf (match 0xf000500b, mask 0xfc00707f)
// wfwmacc.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VFP_VF_LOOP_WIDE
({
  vd = f32_mulAdd(rs1, vs2, vd);
},
{
  vd = f64_mulAdd(rs1, vs2, vd);
})
