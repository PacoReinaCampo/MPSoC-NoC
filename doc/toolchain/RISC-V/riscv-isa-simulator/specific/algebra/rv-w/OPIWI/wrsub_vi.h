// wrsub_wi (match 0x0c00300b, mask 0xfc00707f)
// wrsub.wi: wm, ws2, simm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_LOOP
({
  vd = simm5 - vs2;
})
