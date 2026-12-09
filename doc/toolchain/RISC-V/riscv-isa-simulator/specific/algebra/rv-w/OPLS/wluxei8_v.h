// wluxei8_w (match 0x04000007, mask 0xfc00707f)
// wluxei8.w: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LD_INDEX(e8, true);
