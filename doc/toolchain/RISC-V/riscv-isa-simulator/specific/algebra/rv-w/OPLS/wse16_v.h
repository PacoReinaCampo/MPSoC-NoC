// wse16_w (match 0x00005027, mask 0xfdf0707f)
// wse16.w: wm, rs1, ws3. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_ST(0, (i * nf + fn), uint16, false);
