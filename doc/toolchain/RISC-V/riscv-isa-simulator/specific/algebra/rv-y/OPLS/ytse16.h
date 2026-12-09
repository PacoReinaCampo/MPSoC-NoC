// ytse16 (match 0x32007027, mask 0xfe007fff)
// ytse16: rs2, rs1. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require_extension(EXT_ZVT16E);
ZVT_LDST(uint16_t, true)
