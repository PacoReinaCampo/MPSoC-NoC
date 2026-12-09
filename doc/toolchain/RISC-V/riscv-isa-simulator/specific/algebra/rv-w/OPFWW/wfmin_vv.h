// wfmin_ww (match 0x1000100b, mask 0xfc00707f)
// wfmin.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfmin vd, vs2, vs1

require_zvfbfa

VI_VFP_VV_LOOP
({
  vd = VFP_FP_OP_16(min, vs2, vs1);
},
{
  vd = f32_min(vs2, vs1);
},
{
  vd = f64_min(vs2, vs1);
})
