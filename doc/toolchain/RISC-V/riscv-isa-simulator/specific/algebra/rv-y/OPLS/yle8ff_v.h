// yle8ff_y (match 0x01000007, mask 0xfdf0707f)
// yle8ff.y: ym, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_LDST_FF(int8);
