// wmxnor_mm (match 0x7e00200b, mask 0xfe00707f)
// wmxnor.mm: ws2, ws1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_LOOP_MASK(!(vs2 ^ vs1));
