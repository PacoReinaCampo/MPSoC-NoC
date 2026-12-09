// wle32ff_w (match 0x01006007, mask 0xfdf0707f)
// wle32ff.w: wm, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LDST_FF(int32);
