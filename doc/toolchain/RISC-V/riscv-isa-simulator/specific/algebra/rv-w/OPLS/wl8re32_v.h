// wl8re32_w (match 0xe2806007, mask 0xfff0707f)
// wl8re32.w: rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LD_WHOLE(uint32);
