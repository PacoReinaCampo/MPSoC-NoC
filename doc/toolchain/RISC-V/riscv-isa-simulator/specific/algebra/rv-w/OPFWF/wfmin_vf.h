// wfmin_wf (match 0x1000500b, mask 0xfc00707f)
// wfmin.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfmin vd, vs2, rs1

require_zvfbfa

VI_VFP_VF_LOOP
({
  vd = VFP_FP_OP_16(min, vs2, rs1);
},
{
  vd = f32_min(vs2, rs1);
},
{
  vd = f64_min(vs2, rs1);
})
