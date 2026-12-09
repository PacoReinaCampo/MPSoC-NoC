// wfmul_ww (match 0x9000100b, mask 0xfc00707f)
// wfmul.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfmul.vv vd, vs1, vs2, vm
require_zvfbfa

VI_VFP_VV_LOOP
({
  vd = VFP_FP_OP_16(mul, vs1, vs2);
},
{
  vd = f32_mul(vs1, vs2);
},
{
  vd = f64_mul(vs1, vs2);
})
