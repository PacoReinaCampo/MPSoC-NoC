// wsse32_w (match 0x08006027, mask 0xfc00707f)
// wsse32.w: wm, rs2, rs1, ws3. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_ST(i * RS2, fn, uint32, false);
