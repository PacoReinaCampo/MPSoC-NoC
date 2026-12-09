// wor_wi (match 0x2800300b, mask 0xfc00707f)
// wor.wi: wm, ws2, simm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_LOOP
({
  vd = simm5 | vs2;
})
