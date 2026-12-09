// wlse16_w (match 0x08005007, mask 0xfc00707f)
// wlse16.w: wm, rs2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LD(i * RS2, fn, int16, false);
