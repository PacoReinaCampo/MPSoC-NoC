// ysse8_y (match 0x08000027, mask 0xfc00707f)
// ysse8.y: ym, rs2, rs1, ys3. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_ST(i * RS2, fn, uint8, false);
