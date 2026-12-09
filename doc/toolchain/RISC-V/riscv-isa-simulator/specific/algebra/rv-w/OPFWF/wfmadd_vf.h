// wfmadd_wf (match 0xa000500b, mask 0xfc00707f)
// wfmadd.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require_zvfbfa

VI_VFP_VF_LOOP
({
  vd = VFP_MULADD_16(vd, rs1, vs2);
},
{
  vd = f32_mulAdd(vd, rs1, vs2);
},
{
  vd = f64_mulAdd(vd, rs1, vs2);
})
