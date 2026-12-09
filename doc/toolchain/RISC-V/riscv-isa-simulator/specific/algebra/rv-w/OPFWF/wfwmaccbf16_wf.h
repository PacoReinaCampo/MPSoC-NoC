// wfwmaccbf16_wf (match 0xec00500b, mask 0xfc00707f)
// wfwmaccbf16.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfwmaccbf16.vf vd, vs2, rs1
VI_VFP_BF16_VF_LOOP_WIDE
({
  vd = f32_mulAdd(rs1, vs2, vd);
})
