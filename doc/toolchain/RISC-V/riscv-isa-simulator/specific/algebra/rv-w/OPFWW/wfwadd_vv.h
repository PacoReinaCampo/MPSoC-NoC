// wfwadd_ww (match 0xc000100b, mask 0xfc00707f)
// wfwadd.ww: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');

require_zvfbfa

VI_VFP_VV_LOOP_WIDE
({
  vd = f32_add(vs2, vs1);
},
{
  vd = f64_add(vs2, vs1);
})
