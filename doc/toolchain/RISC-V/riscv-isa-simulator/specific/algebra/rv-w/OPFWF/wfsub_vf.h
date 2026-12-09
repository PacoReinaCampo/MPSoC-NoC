// wfsub_wf (match 0x0800500b, mask 0xfc00707f)
// wfsub.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfsub.vf vd, vs2, rs1
require_zvfbfa

VI_VFP_VF_LOOP
({
  vd = VFP_FP_OP_16(sub, vs2, rs1);
},
{
  vd = f32_sub(vs2, rs1);
},
{
  vd = f64_sub(vs2, rs1);
})
