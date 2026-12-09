// wl2re32_w (match 0x22806007, mask 0xfff0707f)
// wl2re32.w: rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LD_WHOLE(uint32);
