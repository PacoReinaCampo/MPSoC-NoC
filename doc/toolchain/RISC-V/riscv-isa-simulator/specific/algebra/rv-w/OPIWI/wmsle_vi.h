// wmsle_wi (match 0x7400300b, mask 0xfc00707f)
// wmsle.wi: wm, ws2, simm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_LOOP_CMP
({
  res = vs2 <= simm5;
})
