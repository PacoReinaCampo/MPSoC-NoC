// wfwmaccbf16_ww (match 0xec00100b, mask 0xfc00707f)
// wfwmaccbf16.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfwmaccbf16.vv vd, vs2, vs1
VI_VFP_BF16_VV_LOOP_WIDE
({
  vd = f32_mulAdd(vs1, vs2, vd);
})
