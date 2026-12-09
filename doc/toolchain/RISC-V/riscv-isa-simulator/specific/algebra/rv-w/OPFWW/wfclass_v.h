// wfclass_w (match 0x4c08100b, mask 0xfc0ff07f)
// wfclass.w: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfclass.v vd, vs2, vm
VI_VFP_V_LOOP
({
  vd = f16(P.VU.altfmt ? bf16_classify(bf16(vs2)) : f16_classify(vs2));
},
{
  vd = f32(f32_classify(vs2));
},
{
  vd = f64(f64_classify(vs2));
})
