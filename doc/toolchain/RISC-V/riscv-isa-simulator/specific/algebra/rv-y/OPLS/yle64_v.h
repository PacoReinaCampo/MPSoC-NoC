// yle64_y (match 0x00007007, mask 0xfdf0707f)
// yle64.y: ym, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_LD(0, (i * nf + fn), int64, false);
