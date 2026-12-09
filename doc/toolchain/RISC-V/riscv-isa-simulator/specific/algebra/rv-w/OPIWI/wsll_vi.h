// wsll_wi (match 0x9400300b, mask 0xfc00707f)
// wsll.wi: wm, ws2, zimm5, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VI_ULOOP
({
  vd = vs2 << (zimm5 & (sew - 1));
})
