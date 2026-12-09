// ylse8_y (match 0x08000007, mask 0xfc00707f)
// ylse8.y: ym, rs2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_LD(i * RS2, fn, int8, false);
