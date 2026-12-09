// wle64_w (match 0x00007007, mask 0xfdf0707f)
// wle64.w: wm, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LD(0, (i * nf + fn), int64, false);
