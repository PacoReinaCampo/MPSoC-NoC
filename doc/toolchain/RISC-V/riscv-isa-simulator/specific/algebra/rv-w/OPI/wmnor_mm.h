// wmnor_mm (match 0x7a00200b, mask 0xfe00707f)
// wmnor.mm: ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LOOP_MASK(!(vs2 | vs1));
