// yse16_y (match 0x00005027, mask 0xfdf0707f)
// yse16.y: ym, rs1, ys3. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_ST(0, (i * nf + fn), uint16, false);
