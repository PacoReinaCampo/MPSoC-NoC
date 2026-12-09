// wfncvt_sat_f_f_q (match 0x480d900b, mask 0xfc0ff07f)
// wfncvt.sat.f.f.q: wm, ws2, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
// vfncvt.sat.f.f.q vd, vs2, vm
VI_VFP_NCVT_FP_TO_OFP8(
    {
      vd = P.VU.altfmt ? f32_to_e5m2(vs2, true) : f32_to_e4m3(vs2, true);
    },                                                       // BODY
    { require_extension(EXT_ZVFOFP8MIN); }                   // CHECK
)
