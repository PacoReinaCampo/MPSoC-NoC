// wfsgnjn_wf (match 0x2400500b, mask 0xfc00707f)
// wfsgnjn.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfsgnn
VI_VFP_VF_LOOP
({
  vd = fsgnj16(vs2.v, rs1.v, true, false);
},
{
  vd = fsgnj32(vs2.v, rs1.v, true, false);
},
{
  vd = fsgnj64(vs2.v, rs1.v, true, false);
})
