// yfwmaccbf16_yy (match 0xec00102b, mask 0xfc00707f)
// yfwmaccbf16.yy: ym, ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfwmaccbf16.vv vd, vs2, vs1
VI_VFP_BF16_VV_LOOP_WIDE
({
  vd = f32_mulAdd(vs1, vs2, vd);
})
