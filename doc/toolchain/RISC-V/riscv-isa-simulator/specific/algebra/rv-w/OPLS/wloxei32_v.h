// wloxei32_w (match 0x0c006007, mask 0xfc00707f)
// wloxei32.w: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LD_INDEX(e32, true);
