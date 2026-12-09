// ytle32 (match 0x52007007, mask 0xfe007fff)
// ytle32: rs2, rs1. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
ZVT_LDST(uint32_t, false)
