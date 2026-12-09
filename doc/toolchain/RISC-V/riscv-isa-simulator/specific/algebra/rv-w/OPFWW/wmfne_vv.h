// wmfne_ww (match 0x7000100b, mask 0xfc00707f)
// wmfne.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require_zvfbfa

VI_VFP_VV_LOOP_CMP
({
  res = !VFP_OP_16(eq, vs2, vs1);
},
{
  res = !f32_eq(vs2, vs1);
},
{
  res = !f64_eq(vs2, vs1);
})
