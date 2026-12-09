// ysse64_y (match 0x08007027, mask 0xfc00707f)
// ysse64.y: ym, rs2, rs1, ys3. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_ST(i * RS2, fn, uint64, false);
