// wfredmin_ws (match 0x1400100b, mask 0xfc00707f)
// wfredmin.ws: wm, ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
bool is_propagate = false;
VI_VFP_VV_LOOP_REDUCTION
({
  vd_0 = f16_min(vd_0, vs2);
},
{
  vd_0 = f32_min(vd_0, vs2);
},
{
  vd_0 = f64_min(vd_0, vs2);
})
