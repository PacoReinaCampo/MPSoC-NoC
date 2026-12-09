// ytle64 (match 0x72007007, mask 0xfe007fff)
// ytle64: rs2, rs1. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require_extension(EXT_ZVT64E);
ZVT_LDST(uint64_t, false)
