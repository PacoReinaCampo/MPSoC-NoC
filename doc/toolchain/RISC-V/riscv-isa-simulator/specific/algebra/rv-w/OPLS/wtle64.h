// wtle64 (match 0x72007007, mask 0xfe007fff)
// wtle64: rs2, rs1. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require_extension(EXT_ZVT64E);
ZVT_LDST(uint64_t, false)
