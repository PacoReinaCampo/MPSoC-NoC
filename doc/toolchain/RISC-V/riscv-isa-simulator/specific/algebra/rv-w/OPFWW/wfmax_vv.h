// wfmax_ww (match 0x1800100b, mask 0xfc00707f)
// wfmax.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfmax

require_zvfbfa

VI_VFP_VV_LOOP
({
  vd = VFP_FP_OP_16(max, vs2, vs1);
},
{
  vd = f32_max(vs2, vs1);
},
{
  vd = f64_max(vs2, vs1);
})
