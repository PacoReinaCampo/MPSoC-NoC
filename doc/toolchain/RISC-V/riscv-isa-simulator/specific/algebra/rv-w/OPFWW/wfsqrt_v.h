// wfsqrt_w (match 0x4c00100b, mask 0xfc0ff07f)
// wfsqrt.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_NON_ALTFMT_INSN

VI_VFP_V_LOOP
({
  vd = f16_sqrt(vs2);
},
{
  vd = f32_sqrt(vs2);
},
{
  vd = f64_sqrt(vs2);
})
