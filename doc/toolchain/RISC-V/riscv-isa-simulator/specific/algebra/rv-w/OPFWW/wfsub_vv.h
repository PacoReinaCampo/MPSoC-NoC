// wfsub_ww (match 0x0800100b, mask 0xfc00707f)
// wfsub.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfsub.vv vd, vs2, vs1
require_zvfbfa

VI_VFP_VV_LOOP
({
  vd = VFP_FP_OP_16(sub, vs2, vs1);
},
{
  vd = f32_sub(vs2, vs1);
},
{
  vd = f64_sub(vs2, vs1);
})
