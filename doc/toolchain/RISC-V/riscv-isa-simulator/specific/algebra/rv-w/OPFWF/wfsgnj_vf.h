// wfsgnj_wf (match 0x2000500b, mask 0xfc00707f)
// wfsgnj.wf: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfsgnj vd, vs2, vs1
VI_VFP_VF_LOOP
({
  vd = fsgnj16(vs2.v, rs1.v, false, false);
},
{
  vd = fsgnj32(vs2.v, rs1.v, false, false);
},
{
  vd = fsgnj64(vs2.v, rs1.v, false, false);
})
