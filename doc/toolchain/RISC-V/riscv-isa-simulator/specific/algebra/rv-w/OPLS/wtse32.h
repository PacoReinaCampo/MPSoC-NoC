// wtse32 (match 0x52007027, mask 0xfe007fff)
// wtse32: rs2, rs1. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
ZVT_LDST(uint32_t, true)
