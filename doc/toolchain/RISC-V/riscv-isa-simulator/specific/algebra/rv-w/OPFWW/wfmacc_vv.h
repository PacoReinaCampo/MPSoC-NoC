// wfmacc_ww (match 0xb000100b, mask 0xfc00707f)
// wfmacc.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');

require_zvfbfa

VI_VFP_VV_LOOP
({
  vd = VFP_MULADD_16(vs1, vs2, vd);
},
{
  vd = f32_mulAdd(vs1, vs2, vd);
},
{
  vd = f64_mulAdd(vs1, vs2, vd);
})
