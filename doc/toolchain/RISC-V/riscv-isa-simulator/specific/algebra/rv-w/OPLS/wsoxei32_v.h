// wsoxei32_w (match 0x0c006027, mask 0xfc00707f)
// wsoxei32.w: wm, ws2, rs1, ws3. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_ST_INDEX(e32, true);
