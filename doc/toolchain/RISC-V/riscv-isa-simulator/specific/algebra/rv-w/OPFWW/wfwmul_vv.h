// wfwmul_ww (match 0xe000100b, mask 0xfc00707f)
// wfwmul.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VFP_VV_LOOP_WIDE
({
  vd = f32_mul(vs2, vs1);
},
{
  vd = f64_mul(vs2, vs1);
})
