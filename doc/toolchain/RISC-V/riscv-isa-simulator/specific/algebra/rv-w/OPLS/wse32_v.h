// wse32_w (match 0x00006027, mask 0xfdf0707f)
// wse32.w: wm, rs1, ws3. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_ST(0, (i * nf + fn), uint32, false);
