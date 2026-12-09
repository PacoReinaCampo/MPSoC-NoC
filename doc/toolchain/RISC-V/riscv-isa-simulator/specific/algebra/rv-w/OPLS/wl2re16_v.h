// wl2re16_w (match 0x22805007, mask 0xfff0707f)
// wl2re16.w: rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LD_WHOLE(uint16);
