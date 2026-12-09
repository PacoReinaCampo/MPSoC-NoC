// wtle8 (match 0x12007007, mask 0xfe007fff)
// wtle8: rs2, rs1. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require_extension(EXT_ZVT8E);
ZVT_LDST(uint8_t, false)
