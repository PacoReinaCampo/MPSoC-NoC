// wfmax_wf (match 0x1800500b, mask 0xfc00707f)
// wfmax.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfmax

require_zvfbfa

VI_VFP_VF_LOOP
({
  vd = VFP_FP_OP_16(max, vs2, rs1);
},
{
  vd = f32_max(vs2, rs1);
},
{
  vd = f64_max(vs2, rs1);
})
