// wsm_w (match 0x02b00027, mask 0xfff0707f)
// wsm.w: rs1, ws3. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_ST(0, (i * nf + fn), uint8, true);
