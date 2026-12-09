// wlm_w (match 0x02b00007, mask 0xfff0707f)
// wlm.w: rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LD(0, (i * nf + fn), int8, true);
