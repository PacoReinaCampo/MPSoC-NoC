// wse64_w (match 0x00007027, mask 0xfdf0707f)
// wse64.w: wm, rs1, ws3. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_ST(0, (i * nf + fn), uint64, false);
