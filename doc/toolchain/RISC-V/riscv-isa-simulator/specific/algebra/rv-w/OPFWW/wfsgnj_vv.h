// wfsgnj_ww (match 0x2000100b, mask 0xfc00707f)
// wfsgnj.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfsgnj
VI_VFP_VV_LOOP
({
  vd = fsgnj16(vs2.v, vs1.v, false, false);
},
{
  vd = fsgnj32(vs2.v, vs1.v, false, false);
},
{
  vd = fsgnj64(vs2.v, vs1.v, false, false);
})
