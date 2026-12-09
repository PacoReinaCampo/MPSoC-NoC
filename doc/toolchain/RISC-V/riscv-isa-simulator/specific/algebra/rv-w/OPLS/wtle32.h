// wtle32 (match 0x52007007, mask 0xfe007fff)
// wtle32: rs2, rs1. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
ZVT_LDST(uint32_t, false)
