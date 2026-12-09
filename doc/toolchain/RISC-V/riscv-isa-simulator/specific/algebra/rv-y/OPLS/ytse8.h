// ytse8 (match 0x12007027, mask 0xfe007fff)
// ytse8: rs2, rs1. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require_extension(EXT_ZVT8E);
ZVT_LDST(uint8_t, true)
