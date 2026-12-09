// ymxnor_mm (match 0x7e00202b, mask 0xfe00707f)
// ymxnor.mm: ys2, ys1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_LOOP_MASK(!(vs2 ^ vs1));
