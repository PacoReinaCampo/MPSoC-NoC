// wfmul_wf (match 0x9000500b, mask 0xfc00707f)
// wfmul.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfmul.vf vd, vs2, rs1, vm
require_zvfbfa

VI_VFP_VF_LOOP
({
  vd = VFP_FP_OP_16(mul, vs2, rs1);
},
{
  vd = f32_mul(vs2, rs1);
},
{
  vd = f64_mul(vs2, rs1);
})
