// yle8_y (match 0x00000007, mask 0xfdf0707f)
// yle8.y: ym, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_LD(0, (i * nf + fn), int8, false);
