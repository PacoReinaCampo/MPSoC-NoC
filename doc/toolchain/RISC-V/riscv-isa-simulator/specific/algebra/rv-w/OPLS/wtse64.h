// wtse64 (match 0x72007027, mask 0xfe007fff)
// wtse64: rs2, rs1. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require_extension(EXT_ZVT64E);
ZVT_LDST(uint64_t, true)
