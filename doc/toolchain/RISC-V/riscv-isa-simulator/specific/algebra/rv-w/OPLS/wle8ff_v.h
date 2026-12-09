// wle8ff_w (match 0x01000007, mask 0xfdf0707f)
// wle8ff.w: wm, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LDST_FF(int8);
