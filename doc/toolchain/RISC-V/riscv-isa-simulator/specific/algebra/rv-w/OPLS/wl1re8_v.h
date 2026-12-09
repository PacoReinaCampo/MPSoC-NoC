// wl1re8_w (match 0x02800007, mask 0xfff0707f)
// wl1re8.w: rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LD_WHOLE(uint8);
