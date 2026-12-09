// wfrdiv_wf (match 0x8400500b, mask 0xfc00707f)
// wfrdiv.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_NON_ALTFMT_INSN

VI_VFP_VF_LOOP
({
  vd = f16_div(rs1, vs2);
},
{
  vd = f32_div(rs1, vs2);
},
{
  vd = f64_div(rs1, vs2);
})
