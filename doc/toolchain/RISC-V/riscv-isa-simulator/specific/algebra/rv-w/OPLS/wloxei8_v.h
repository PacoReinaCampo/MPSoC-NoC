// wloxei8_w (match 0x0c000007, mask 0xfc00707f)
// wloxei8.w: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LD_INDEX(e8, true);
